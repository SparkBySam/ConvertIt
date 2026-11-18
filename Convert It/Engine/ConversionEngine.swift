import Foundation

struct ConversionResult: Equatable {
    let value: String
    let detail: String?
    let formula: String?

    init(value: String, detail: String? = nil, formula: String? = nil) {
        self.value = value
        self.detail = detail
        self.formula = formula
    }

    static let empty = ConversionResult(value: "—", detail: nil, formula: nil)

    var copyText: String {
        var parts = [value]
        if let detail, !detail.isEmpty { parts.append(detail) }
        if let formula, !formula.isEmpty { parts.append(formula) }
        return parts.joined(separator: "\n")
    }

    var numericValue: String {
        value.split(separator: " ").first.map(String.init) ?? value
    }
}

enum ConversionEngine {
    static func convert(
        value: Double,
        from: ConversionUnit,
        to: ConversionUnit,
        dataSizeBinary: Bool = false,
        decimalPlaces: Int? = nil
    ) -> ConversionResult? {
        if case .timeZone = from, case .timeZone = to {
            return nil
        }

        if case .currency = from, case .currency = to {
            return nil
        }

        if from.category == .fuelEconomy, to.category == .fuelEconomy {
            return convertFuelEconomy(value: value, from: from, to: to, decimalPlaces: decimalPlaces)
        }

        if from.isNumberBase, to.isNumberBase {
            return convertNumberBase(raw: formatIntegerRaw(value), from: from, to: to)
        }

        if let fromEntry = from.catalogEntry, let toEntry = to.catalogEntry,
           let fromBytes = UnitCatalog.storageBytes(for: fromEntry, binary: dataSizeBinary),
           let toBytes = UnitCatalog.storageBytes(for: toEntry, binary: dataSizeBinary) {
            let bytes = value * fromBytes
            let converted = bytes / toBytes
            return ConversionResult(
                value: formatDataSize(converted, unit: to, decimalPlaces: decimalPlaces),
                detail: nil,
                formula: nil
            )
        }

        guard let fromEntry = from.catalogEntry,
              let toEntry = to.catalogEntry,
              let baseValue = UnitCatalog.toBase(value: value, unit: fromEntry),
              let converted = UnitCatalog.fromBase(baseValue, unit: toEntry) else {
            return nil
        }

        return ConversionResult(
            value: format(converted, unit: to, decimalPlaces: decimalPlaces),
            detail: nil,
            formula: UnitCatalog.formulaText(from: from, to: to)
        )
    }

    static func convertTime(
        date: Date,
        hour: Int,
        minute: Int,
        from timeZoneID: String,
        to targetTimeZoneID: String
    ) -> ConversionResult? {
        guard let fromTZ = TimeZone(identifier: timeZoneID),
              let toTZ = TimeZone(identifier: targetTimeZoneID) else {
            return nil
        }

        var calendar = Calendar.current
        calendar.timeZone = fromTZ

        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = hour
        components.minute = minute
        components.second = 0

        guard let sourceDate = calendar.date(from: components) else {
            return nil
        }

        let timeFormatter = DateFormatter()
        timeFormatter.timeZone = toTZ
        timeFormatter.dateFormat = "h:mm a"

        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = toTZ
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none

        let fromAbbr = fromTZ.abbreviation(for: sourceDate) ?? timeZoneID
        let toAbbr = toTZ.abbreviation(for: sourceDate) ?? targetTimeZoneID

        return ConversionResult(
            value: timeFormatter.string(from: sourceDate),
            detail: "\(dateFormatter.string(from: sourceDate)) · \(String(format: "%02d:%02d", hour, minute)) \(fromAbbr) → \(toAbbr)"
        )
    }

    private static func convertFuelEconomy(
        value: Double,
        from: ConversionUnit,
        to: ConversionUnit,
        decimalPlaces: Int?
    ) -> ConversionResult? {
        guard value > 0 else { return nil }
        guard let fromEntry = from.catalogEntry,
              let toEntry = to.catalogEntry,
              let fromKind = UnitCatalog.fuelKind(fromEntry),
              let toKind = UnitCatalog.fuelKind(toEntry) else {
            return nil
        }

        let asL100 = toLitersPer100Km(value: value, kind: fromKind)
        let converted = fromLitersPer100Km(asL100, kind: toKind)

        return ConversionResult(
            value: format(converted, unit: to, decimalPlaces: decimalPlaces),
            detail: nil,
            formula: nil
        )
    }

    private static func toLitersPer100Km(value: Double, kind: CatalogConversionKind) -> Double {
        switch kind {
        case .fuelMPG: 235.214583 / value
        case .fuelL100: value
        case .fuelKmPerL: 100.0 / value
        default: value
        }
    }

    private static func fromLitersPer100Km(_ l100: Double, kind: CatalogConversionKind) -> Double {
        switch kind {
        case .fuelMPG: 235.214583 / l100
        case .fuelL100: l100
        case .fuelKmPerL: 100.0 / l100
        default: l100
        }
    }

    /// Integer number-base conversion (decimal / binary / octal / hex).
    static func convertNumberBase(
        raw: String,
        from: ConversionUnit,
        to: ConversionUnit
    ) -> ConversionResult? {
        guard from.isNumberBase, to.isNumberBase else { return nil }
        guard let integer = parseInteger(raw, base: from) else { return nil }
        let formatted = formatInteger(integer, base: to)
        return ConversionResult(
            value: "\(formatted) \(to.shortLabel)",
            detail: "\(raw.trimmingCharacters(in: .whitespacesAndNewlines)) \(from.shortLabel) → \(to.shortLabel)"
        )
    }

    private static func parseInteger(_ raw: String, base unit: ConversionUnit) -> UInt64? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        text = text.replacingOccurrences(of: ",", with: "")
        text = text.replacingOccurrences(of: " ", with: "")

        guard let radix = unit.numberBaseRadix else { return nil }

        switch radix {
        case 10:
            if text.hasPrefix("0x") || text.hasPrefix("0b") || text.hasPrefix("0o") { return nil }
            return UInt64(text, radix: 10)
        case 2:
            if text.hasPrefix("0b") { text = String(text.dropFirst(2)) }
            return UInt64(text, radix: 2)
        case 8:
            if text.hasPrefix("0o") { text = String(text.dropFirst(2)) }
            return UInt64(text, radix: 8)
        case 16:
            if text.hasPrefix("0x") { text = String(text.dropFirst(2)) }
            return UInt64(text, radix: 16)
        default:
            return UInt64(text, radix: radix)
        }
    }

    private static func formatInteger(_ value: UInt64, base unit: ConversionUnit) -> String {
        guard let radix = unit.numberBaseRadix else { return String(value) }
        return String(value, radix: radix)
    }

    private static func formatIntegerRaw(_ value: Double) -> String {
        if value >= 0, value <= Double(UInt64.max), value.rounded() == value {
            return String(UInt64(value))
        }
        return String(format: "%.0f", value)
    }

    static func format(_ value: Double, unit: ConversionUnit, decimalPlaces: Int? = nil) -> String {
        let formatted = formatNumber(value, decimalPlaces: decimalPlaces)
        return "\(formatted) \(unit.shortLabel)"
    }

    static func formatNumber(_ value: Double, decimalPlaces: Int? = nil) -> String {
        if let decimalPlaces {
            return String(format: "%.\(max(0, min(decimalPlaces, 10)))f", value)
        }

        let absValue = abs(value)
        if absValue >= 1_000_000 || (absValue > 0 && absValue < 0.001) {
            return String(format: "%.6g", value)
        }
        if absValue >= 100 {
            return String(format: "%.2f", value)
        }
        return String(format: "%.4g", value)
    }

    private static func formatDataSize(_ value: Double, unit: ConversionUnit, decimalPlaces: Int?) -> String {
        let formatted = formatNumber(value, decimalPlaces: decimalPlaces)
        return "\(formatted) \(unit.shortLabel)"
    }
}
