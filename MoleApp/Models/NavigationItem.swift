import Foundation

enum NavigationItem: String, CaseIterable, Identifiable {
    case status
    case clean
    case uninstall
    case purge
    case installer
    case optimize
    case analyze

    var id: String { rawValue }

    var title: String {
        switch self {
        case .status: return "Status"
        case .clean: return "Deep Clean"
        case .uninstall: return "Uninstall Apps"
        case .purge: return "Project Purge"
        case .installer: return "Installers"
        case .optimize: return "Optimize"
        case .analyze: return "Disk Analyzer"
        }
    }

    var symbolName: String {
        switch self {
        case .status: return "bolt.fill"
        case .clean: return "sparkles"
        case .uninstall: return "trash.fill"
        case .purge: return "folder.badge.minus"
        case .installer: return "shippingbox.fill"
        case .optimize: return "slider.horizontal.3"
        case .analyze: return "chart.bar.doc.horizontal.fill"
        }
    }
}
