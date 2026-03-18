import SwiftUI

struct TrackedStockDefinition: Hashable, Sendable {
    let displaySymbol: String
    let name: String
}

enum AppFormatters {
    static func currency(_ value: Double?) -> String {
        guard let value else { return "N/A" }
        return value.formatted(.currency(code: "INR").precision(.fractionLength(2)))
    }

    static func number(_ value: Double?) -> String {
        guard let value else { return "N/A" }
        return value.formatted(.number.precision(.fractionLength(2)))
    }

    static func percent(_ value: Double?) -> String {
        guard let value else { return "N/A" }
        return value.formatted(.percent.precision(.fractionLength(2)))
    }

    static func signedPercent(_ value: Double?) -> String {
        guard let value else { return "N/A" }
        let sign = value > 0 ? "+" : ""
        return "\(sign)\(value.formatted(.number.precision(.fractionLength(2))))%"
    }

    static func compactNumber(_ value: Double?) -> String {
        guard let value else { return "N/A" }
        let absoluteValue = abs(value)
        let sign = value < 0 ? "-" : ""

        switch absoluteValue {
        case 10_000_000_000...:
            return "\(sign)\((absoluteValue / 10_000_000_000).formatted(.number.precision(.fractionLength(2))))K Cr"
        case 10_000_000...:
            return "\(sign)\((absoluteValue / 10_000_000).formatted(.number.precision(.fractionLength(2)))) Cr"
        case 100_000...:
            return "\(sign)\((absoluteValue / 100_000).formatted(.number.precision(.fractionLength(2)))) L"
        case 1_000...:
            return "\(sign)\((absoluteValue / 1_000).formatted(.number.precision(.fractionLength(2)))) K"
        default:
            return "\(sign)\(absoluteValue.formatted(.number.precision(.fractionLength(0))))"
        }
    }

    static func marketCapInCrores(_ value: Double?) -> String {
        guard let value else { return "N/A" }

        switch value {
        case 100_000...:
            return "\((value / 100_000).formatted(.number.precision(.fractionLength(2)))) L Cr"
        case 100...:
            return "\((value / 100).formatted(.number.precision(.fractionLength(2)))) K Cr"
        default:
            return "\(value.formatted(.number.precision(.fractionLength(2)))) Cr"
        }
    }

    static func volumeInLakhs(_ value: Double?) -> String {
        guard let value else { return "N/A" }

        switch value {
        case 100...:
            return "\((value / 100).formatted(.number.precision(.fractionLength(2)))) Cr"
        default:
            return "\(value.formatted(.number.precision(.fractionLength(2)))) L"
        }
    }
}

enum AppColors {
    static func changeColor(for value: Double?) -> Color {
        guard let value else { return .secondary }
        return value >= 0 ? .green : .red
    }
}

extension Array {
    nonisolated func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }

        return stride(from: 0, to: count, by: size).map { startIndex in
            Array(self[startIndex..<Swift.min(startIndex + size, count)])
        }
    }
}
