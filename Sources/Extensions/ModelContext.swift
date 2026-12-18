import Foundation
import SwiftData

extension ModelContext {

  /// Used to clean up the stored model data which should
  /// only be called on launch before the data is used
  func cleanup(binRetention: BinRetention) -> Void {
    let today = Calendar.current.startOfDay(for: .now)

    // Define the descriptors to fetch the task
    // sheets and tasks that are in the bin
    let sheetDescriptor = FetchDescriptor<TaskSheetModel>(
      predicate: #Predicate { $0.binnedDate != nil }
    )

    let taskDescriptor = FetchDescriptor<TaskModel>(
      predicate: #Predicate { $0.binnedDate != nil }
    )

    let binnedSheets = (try? self.fetch(sheetDescriptor)) ?? []
    let binnedTasks = (try? self.fetch(taskDescriptor)) ?? []

    let expiredSheets = binnedSheets.filter { sheet in
      binRetention.expiryDate(from: sheet.binnedDate ?? .now) < today
    }

    let expiredTasks = binnedTasks.filter { task in
      binRetention.expiryDate(from: task.binnedDate ?? .now) < today
    }

    // Delete each one individually rather than as a batch
    // so the sheet tasks are guaranteed to cascade delete
    expiredSheets.forEach { self.delete($0) }
    expiredTasks.forEach { self.delete($0) }

    try? self.save()
  }
}
