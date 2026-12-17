import Foundation
import ActivityKit

struct Focus: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var end: Date
    }
    let start: Date
    let title: String
    let symbol: String
}
