import DataDetection
import Foundation
import FoundationModels

/// Used to capture tasks from a users
/// input text using the on-device model
final class TaskCaptureManager {

  /// Describes whether some text has anything
  /// in it the user needs or wants to do
  @Generable
  struct CaptureCheck {

    @Guide(description: "Whether the text contains anything the user needs or wants to do")
    let hasTask: Bool
  }

  /// Describes a single captured
  /// task the model should generate
  @Generable
  struct CapturedTask {

    @Guide(
      description:
        """
        An actionable title for the task written in sentence case that \
        starts with a verb and keeps the details from the text, without \
        any due date words
        """
    )
    let title: String

    @Guide(
      description:
        """
        The words from the text that say when the task is due, such as \
        "tomorrow", "by Friday" or "next week". Leave out if the text does \
        not say when the task is due.
        """
    )
    let dueDateText: String?
  }

  private let _model: SystemLanguageModel
  private var _checkSession: LanguageModelSession?
  private var _captureSession: LanguageModelSession?
  private let _checkInstructions: String
  private let _captureInstructions: String

  /// Initialises the `TaskCaptureManager` with
  /// the model and its instructions
  init() {
    self._model = SystemLanguageModel(useCase: .contentTagging)

    self._checkInstructions =
      """
      You check text that the user typed into a task sheet in a to-do list app.

      Decide whether the text contains anything the user needs or wants to do, such as \
      an errand, a chore, a piece of work, an appointment or a problem to fix. A single \
      word naming an errand, place, person or item counts as something to do. So does \
      something the user should, could or would like to do.

      Text that says what to do always contains something to do, even if it does not \
      fit the task sheet. Text that only names things that fit the task sheet, such as \
      a game in a sheet of games to play, also contains something to do.

      Text that is only a greeting, a thank you, a question, small talk, a feeling, an \
      opinion, something that already happened or random characters does not contain \
      anything to do.
      """

    self._captureInstructions =
      """
      Your purpose is to extract tasks from text the user has written \
      in a task sheet, in the order they appear.

      Rules:
        - Split text that mentions several things to do into separate tasks.
        - Text that mentions one thing to do is one task.
        - A list with one item per line or bullet has one task for every item.
        - Only include tasks that are in the text, never invent new ones.
        - Keep items that belong to one action in one task, such as several things to buy.
        - Keep who a task is for in the title.
        - Keep the details that explain a task in its title, such as what it is about, why it is needed or what it is for, but never its date.
        - Dates always go in dueDateText and never in the title.
        - The task sheet is only there to help you understand the text.
        - Include every task in the text, even if the task sheet already has one like it.
        - Never add words or dates that are only in the task sheet.
        - When the text only names things, such as titles, places or items, each one is a task that fits the task sheet.
        - Start each title with the verb that fits the task sheet, following the recent tasks if there are any.
        - When the text says what to do, keep its own verb even if it does not fit the task sheet.

      Examples:
        Text: "Water the garden on Saturday"
        Task: title "Water the garden", dueDateText "on Saturday"

        Text: "Return the jacket to Zara this weekend because it's too small"
        Task: title "Return the jacket to Zara because it's too small", dueDateText "this weekend"

        Task sheet: Films to watch
        Text: "Interstellar and The Martian"
        Tasks: title "Watch Interstellar", title "Watch The Martian"
      """
  }

  /// Used to initialise and prewarm
  /// the model sessions before use
  func startSession() {

    // Only start the model sessions if
    // they do not already exist
    if (self._captureSession != nil) {
      return
    }

    self._checkSession = .init(model: self._model, instructions: self._checkInstructions)
    self._captureSession = .init(model: self._model, instructions: self._captureInstructions)

    // Prewarm both models so they are
    // ready to use when needed
    self._checkSession?.prewarm()
    self._captureSession?.prewarm()
  }

  /// Used to capture tasks from `text` for a task `sheet`
  /// as unsaved pending tasks for the user to review
  func capture(from text: String, in sheet: TaskSheetModel) async throws -> [TaskModel] {

    // Make sure the on device model can be used,
    // throwing a specific error for each reason
    switch self._model.availability {
      case .available:
        break

      case .unavailable(.deviceNotEligible):
        throw TaskCaptureError.deviceNotSupported

      case .unavailable(.appleIntelligenceNotEnabled):
        throw TaskCaptureError.appleIntelligenceDisabled

      case .unavailable(.modelNotReady):
        throw TaskCaptureError.modelNotReady

      case .unavailable:
        throw TaskCaptureError.modelUnavailable
    }

    // Make sure the model sessions have
    // been started and prewarmed
    guard
      let checkSession = self._checkSession,
      let captureSession = self._captureSession
    else {
      throw TaskCaptureError.sessionNotStarted
    }

    // Clear the sessions so they can
    // only be used for one capture
    self._checkSession = nil
    self._captureSession = nil

    let check = try await checkSession.capture(
      CaptureCheck.self,
      from: self._buildPrompt("Text", from: text, in: sheet)
    )

    // Check if any tasks have been
    // found in the input text
    if (check.hasTask == false) {
      throw TaskCaptureError.noTasks
    }

    let capturedTasks = try await captureSession.capture(
      [CapturedTask].self,
      from: self._buildPrompt("Extract the tasks from this text", from: text, in: sheet)
    )

    // Filter the captured tasks to remove any the model
    // made up or where the title says they are already done
    let keptTasks = capturedTasks.filter { task in
      let trimmedTitle = task.title.trimmingCharacters(in: .whitespacesAndNewlines)

      // Make sure the task title set
      // by the model is not empty
      if (trimmedTitle.isEmpty == true) {
        return false
      }

      // Make sure the title is grounded in the input text, if
      // not it's most likely a task that the model has made up
      if (self._isGrounded(trimmedTitle, in: text) == false) {
        return false
      }

      // Leave out tasks the text says are already
      // done, such as "Cleaned the bathroom"
      if (self._isDone(trimmedTitle, in: text) == true) {
        return false
      }

      return true
    }

    // Map the kept tasks into an array of
    // tasks with their due dates resolved
    let tasks = await keptTasks.asyncMap { task in
      let trimmedTitle = task.title.trimmingCharacters(in: .whitespacesAndNewlines)

      // Make sure the title starts with a capital
      // letter as the model doesn't always do this
      let cap = trimmedTitle.prefix(1).uppercased()
      let title = "\(cap)\(trimmedTitle.dropFirst())"

      // Get the sibling titles of the other kept tasks, so detail
      // is only restored from a line that has no other task on it
      let siblingTitles = keptTasks
        .map { $0.title.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { $0 != trimmedTitle }

      // Restore the title detail that the model cut
      // from the end of its line in the text
      let fullTitle = self._restoreDetail(
        of: title,
        from: text,
        siblingTitles: siblingTitles
      )

      if let dueDateText = task.dueDateText {
        let trimmedDate = dueDateText.trimmingCharacters(in: .whitespacesAndNewlines)
        let dueDate = await self._resolveDate(from: trimmedDate)

        return TaskModel(
          // Remove the due date from the end of the title if it resolves as
          // the model sometimes leaves it in, otherwise keep the full title
          title: (dueDate != nil)
            ? self._removeDate(trimmedDate, from: title)
            : fullTitle,
          dueDate: dueDate
        )
      }

      return TaskModel(title: fullTitle)
    }

    // Make sure at least one task
    // was captured from the text
    if (tasks.isEmpty == true) {
      throw TaskCaptureError.noTasks
    }

    return tasks
  }

  /// Used to build a prompt for the model using a custom
  /// `label`, the `text` and the task `sheet` as context
  private func _buildPrompt(_ label: String, from text: String, in sheet: TaskSheetModel) -> String {
    """
    Task sheet: \(sheet.name)
    Task sheet tagline: \(sheet.tagline)

    \(label):

    \(text)
    """
  }

  /// Used to get the words in a given `value` to compare,
  /// leaving out small words such as "the" or "an"
  private func _keyWords(in value: String) -> [String] {

    // Small words that don't show a title
    // is about the same thing as the text
    let smallWords = [
      "an", "as", "at", "be", "by", "do", "go", "if", "in", "is", "it", "me", "my", "no", "of", "on",
      "or", "so", "to", "up", "us", "we", "all", "and", "any", "are", "but", "can", "for", "get", "got",
      "has", "her", "him", "his", "its", "not", "our", "out", "the", "too", "was", "you",
    ]

    return value
      .lowercased()
      .components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "&")).inverted)
      .filter { $0.count >= 2 }
      .filter { smallWords.contains($0) == false }
      .map { String($0.prefix(4)) }
  }

  /// Used to check that a `title` shares at least one word with the
  /// input `text`, which is used to catch tasks the model made up
  private func _isGrounded(_ title: String, in text: String) -> Bool {
    let titleWords = self._keyWords(in: title)
    let textWords = self._keyWords(in: text)

    // Keep the title if it has no
    // words to compare with the text
    if (titleWords.isEmpty == true) {
      return true
    }

    // Keep the title if it shares at
    // least one word with the text
    if (titleWords.contains { textWords.contains($0) } == true) {
      return true
    }

    return false
  }

  /// Used to restore detail the model cut off a
  /// task `title`, using the original `text`
  private func _restoreDetail(of title: String, from text: String, siblingTitles: [String]) -> String {
    for line in text.split(separator: "\n") {

      // Trim the line, any punctuation at its end and any
      // words in front of the task the model leaves out
      let trimmedLine = line
        .trimmingCharacters(in: .whitespaces)
        .replacing(#/[\s.!?,;:]+$/#, with: "")
        .replacing(#/^(i (really )?(need|have|want) to|need to|have to|remember to|don't forget to|i must|please) /#.ignoresCase(), with: "")

      // Only use the line when it starts with the
      // title, so it's the same task written in full
      guard
        let range = trimmedLine.range(
          of: title,
          options: [.caseInsensitive, .anchored]
        )
      else {
        continue
      }

      // Keep the title when another task is on the
      // same line, so tasks are never joined together
      if (siblingTitles.contains { trimmedLine.range(of: $0, options: .caseInsensitive) != nil } == true) {
        return title
      }

      return "\(title)\(trimmedLine[range.upperBound...])"
    }

    return title
  }

  /// Used to check if the `text` says a task
  /// with the given `title` is already done
  private func _isDone(_ title: String, in text: String) -> Bool {
    let words = title
      .lowercased()
      .split(separator: " ")
      .map(String.init)

    // Verbs where the past version
    // doesn't end in "ed"
    let irregularVerbs = [
      "buy": "bought",
      "do": "did",
      "find": "found",
      "get": "got",
      "give": "gave",
      "go": "went",
      "make": "made",
      "meet": "met",
      "pay": "paid",
      "ring": "rang",
      "sell": "sold",
      "send": "sent",
      "speak": "spoke",
      "take": "took",
      "tell": "told",
      "write": "wrote",
    ]

    guard let verb = words.first else {
      return false
    }

    // The rest of the title
    // after the verb
    let rest = words
      .dropFirst()
      .joined(separator: " ")

    if (rest.isEmpty == true) {
      return false
    }

    // Add "d" or "ed" to the verb to get how it's written
    // once done, such as "cleaned" for "clean"
    let regularPast = (verb.hasSuffix("e") == true) ? "\(verb)d" : "\(verb)ed"

    // Use the past form that doesn't end in "ed" when there is one, such as "paid" for
    // "pay", and keep the verb as it is when the model already wrote it in the past
    let pastVerb = (irregularVerbs.values.contains(verb) == true)
      ? verb
      : irregularVerbs[verb] ?? regularPast

    guard
      let range = text.range(
        of: "\(pastVerb) \(rest)",
        options: .caseInsensitive
      )
    else {
      return false
    }

    let wordBefore = text[..<range.lowerBound]
      .split(separator: " ")
      .last?
      .lowercased() ?? ""

    // Make sure it doesn't say it hasn't been
    // done, such as "Haven't paid the bill"
    if (
      wordBefore.hasSuffix("n't") == true ||
      wordBefore.hasSuffix("n’t") == true ||
      ["not", "never"].contains(wordBefore) == true
    ) {
      return false
    }

    return true
  }

  /// Used to remove the due `dateText` from the end
  /// of a `title` when the model has left it in
  private func _removeDate(_ dateText: String, from title: String) -> String {

    // Keep times in the title, such as "at 2pm",
    // as the due date only stores the day
    if (dateText.contains(#/\d:\d\d|\d\s*(am|pm)\b|\bat \d/#.ignoresCase()) == true) {
      return title
    }

    // Only remove the date when it ends the title,
    // so it's never cut out of the middle
    guard let range = title.range(of: dateText, options: [.caseInsensitive, .backwards, .anchored]) else {
      return title
    }

    let start = title[..<range.lowerBound]
    let undatedTitle = start
      .trimmingCharacters(in: .whitespaces)
      .replacing(#/\s+(by|on|for|before|until|due|at|in)$/#.ignoresCase(), with: "")

    // Keep the title as is if removing the date would
    // leave only one word, such as "Prepare for Friday"
    if (undatedTitle.contains(" ") == false) {
      return title
    }

    // Keep the title as is if the date is only the end of
    // a longer word, so only whole words are removed
    if (start.last?.isWhitespace == false) {
      return title
    }

    return undatedTitle
  }

  /// Used to resolve a `Date` relative to now from
  /// a given due date `text` such as "tomorrow"
  private func _resolveDate(from text: String) async -> Date? {
    let calendar = Calendar.current

    if (text.isEmpty == true) {
      return nil
    }

    var options = DataDetector.Options()
    options.documentDate = .now

    // Use the `DataDetector` to detect any matches
    // from the normalised version of the text
    let matches = self._normaliseDate(text).dataDetectorMatches(
      .calendarEvent,
      options: options
    )

    for await match in matches {

      // Extract the start date
      // from the match event
      guard
        case .calendarEvent(let event) = match.details,
        let startDate = event.startDate
      else {
        continue
      }

      let today = calendar.startOfDay(for: .now)
      let date = calendar.startOfDay(for: startDate)

      // Keep dates the user explicitly said are in the past, such
      // as "yesterday" or "last Friday", so they are added as overdue
      if (text.contains(#/\b(yesterday|last)\b/#.ignoresCase()) == true) {
        return date
      }

      // Move other dates that are in
      // the past to next year
      if (date < today) {
        return calendar.date(
          byAdding: .year,
          value: 1,
          to: date
        )
      }

      return date
    }

    return nil
  }

  /// Used to rewrite a due date `text` into a
  /// phrase the `DataDetector` understands
  private func _normaliseDate(_ text: String) -> String {
    let calendar = Calendar.current

    let today = calendar.component(.day, from: .now)
    let daysInMonth = calendar.range(of: .day, in: .month, for: .now)?.count ?? 30

    let weekday = calendar.component(.weekday, from: .now)
    let isWeekend = [1, 7].contains(weekday)

    let daysToFriday = (isWeekend == true) ? 0 : 6 - weekday
    let daysToSaturday = (isWeekend == true) ? 0 : 7 - weekday

    // Define the short day names the
    // `DataDetector` doesn't understand
    let shortDays = [
      "mon": "monday",
      "tue": "tuesday",
      "tues": "tuesday",
      "wed": "wednesday",
      "sat": "saturday",
      "sun": "sunday",
    ]

    // Remove words in front of the date, some of which make the `DataDetector`
    // return today, such as "before Friday", and write out any short day names in full
    let cleanedText = text
      .lowercased()
      .replacing(#/^(by|before|until|due|on|for) /#, with: "")
      .replacing(#/\b(mon|tues?|wed|sat|sun)\b/#) { shortDays[String($0.1)] ?? String($0.1) }

    // Replace phrases that don't name a day
    // with the day that is most likely meant
    let phrases = [
      "this week": "in \(daysToFriday) days",
      "end of the week": "in \(daysToFriday) days",
      "the end of the week": "in \(daysToFriday) days",
      "weekend": "in \(daysToSaturday) days",
      "the weekend": "in \(daysToSaturday) days",
      "this weekend": "in \(daysToSaturday) days",
      "at the weekend": "in \(daysToSaturday) days",
      "next weekend": "Saturday next week",
      "next week": "Monday next week",
      "end of day": "today",
      "end of the day": "today",
      "the end of the day": "today",
      "midday": "today",
      "noon": "today",
      "lunchtime": "today",
      "christmas": "25 December",
      "christmas day": "25 December",
      "christmas eve": "24 December",
      "end of month": "in \(daysInMonth - today) days",
      "end of the month": "in \(daysInMonth - today) days",
      "the end of the month": "in \(daysInMonth - today) days",
      "next month": "in \(daysInMonth - today + 1) days",
    ]

    // If the text matches one of
    // these phrases then return it
    if let phrase = phrases[cleanedText] {
      return phrase
    }

    // If the text is formatted as something such as "the 10th"
    // then work out how many days away that day is
    if let match = cleanedText.wholeMatch(of: #/(?:the )?(\d{1,2})(?:st|nd|rd|th)/#) {
      let day = Int(match.1) ?? 1

      let nextMonth = calendar.date(byAdding: .month, value: 1, to: .now) ?? .now
      let daysInNextMonth = calendar.range(of: .day, in: .month, for: nextMonth)?.count ?? 30

      // Use the day next month if it has already passed, using the
      // last day of the month when it doesn't have that many days
      let days = (day < today)
        ? daysInMonth - today + min(day, daysInNextMonth)
        : min(day, daysInMonth) - today

      return "in \(days) days"
    }

    // Rewrite an amount such as "two weeks" in days as the `DataDetector`
    // requires digits and only understands up to 3 weeks
    let amountRegex = #/(?:in )?(\d{1,3}|a|one|two|three|four|five|six|seven|eight|nine|ten) (day|week|fortnight)s?(?: from now)?/#
    let numbers = [
      "a": 1,
      "one": 1,
      "two": 2,
      "three": 3,
      "four": 4,
      "five": 5,
      "six": 6,
      "seven": 7,
      "eight": 8,
      "nine": 9,
      "ten": 10,
    ]

    let units = [
      "day": 1,
      "week": 7,
      "fortnight": 14,
    ]

    if let match = cleanedText.wholeMatch(of: amountRegex) {

      // If there is a match then extract the
      // number of days to build the phrase
      let amount = Int(match.1) ?? numbers[String(match.1)] ?? 1
      let days = amount * (units[String(match.2)] ?? 1)

      return "in \(days) days"
    }

    return cleanedText
  }
}
