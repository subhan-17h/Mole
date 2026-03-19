import Foundation

struct MoleBinaryLocator {
    var bundledPathProvider: () -> String?
    var fallbackPaths: [String]
    var isExecutable: (String) -> Bool

    init(
        bundledPathProvider: @escaping () -> String?,
        fallbackPaths: [String] = ["/opt/homebrew/bin/mo"],
        isExecutable: @escaping (String) -> Bool
    ) {
        self.bundledPathProvider = bundledPathProvider
        self.fallbackPaths = fallbackPaths
        self.isExecutable = isExecutable
    }

    func locate() -> String? {
        if let bundledPath = bundledPathProvider(), isExecutable(bundledPath) {
            return bundledPath
        }

        for path in fallbackPaths where isExecutable(path) {
            return path
        }

        return nil
    }
}

extension MoleBinaryLocator {
    static func live(bundle: Bundle = .main) -> MoleBinaryLocator {
        MoleBinaryLocator(
            bundledPathProvider: {
                bundle.path(forAuxiliaryExecutable: "mo")
            },
            isExecutable: { path in
                FileManager.default.isExecutableFile(atPath: path)
            }
        )
    }
}
