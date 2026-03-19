import Foundation

enum CommandState: Equatable {
    case idle
    case previewing
    case awaitingConfirmation
    case running
    case finished
    case failed(String)
}
