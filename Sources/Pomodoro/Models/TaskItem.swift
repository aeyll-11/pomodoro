import Foundation
import SwiftData

@Model
final class TaskItem {
    var id: UUID
    var title: String
    var isDone: Bool
    var isCurrent: Bool
    var order: Int
    var createdDate: Date
    var completedDate: Date?

    init(title: String, order: Int) {
        self.id = UUID()
        self.title = title
        self.isDone = false
        self.isCurrent = false
        self.order = order
        self.createdDate = Date()
        self.completedDate = nil
    }
}
