import Foundation

enum ConversionCategory: String, CaseIterable, Identifiable {
    // Everyday physical units (usage-first)
    case temperature
    case distance
    case weight
    case volume
    case area
    case speed
    case pressure
    case energy
    case power
    case angle
    case frequency
    case dataSize
    case fuelEconomy
    case duration
    case force
    // ConvertIt tools / calculators
    case numberBase
    case timeZone
    case currency
    case percentage
    case tip

    var id: String { rawValue }

    var label: String {
        switch self {
        case .temperature: "Temperature"
        case .distance: "Length"
        case .weight: "Weight"
        case .volume: "Volume"
        case .dataSize: "Data Size"
        case .speed: "Speed"
        case .area: "Area"
        case .pressure: "Pressure"
        case .energy: "Energy"
        case .power: "Power"
        case .angle: "Angle"
        case .frequency: "Frequency"
        case .numberBase: "Number Base"
        case .fuelEconomy: "Fuel Economy"
        case .duration: "Time"
        case .force: "Force"
        case .timeZone: "Time Zones"
        case .currency: "Currency"
        case .percentage: "Percentage"
        case .tip: "Tip"
        }
    }

    var isCalculator: Bool {
        self == .percentage || self == .tip || self == .numberBase
    }

    /// Units shown in Guided pickers by default (`primaryOnly: true`).
    func units(dataSizeBinary: Bool = false, primaryOnly: Bool = true) -> [ConversionUnit] {
        switch self {
        case .currency:
            return CurrencyRateStore.supportedCodes.map { .currency($0) }
        case .timeZone, .percentage, .tip:
            return []
        default:
            return UnitCatalog.units(in: self, primaryOnly: primaryOnly, dataSizeBinary: dataSizeBinary)
                .map(\.conversionUnit)
        }
    }

    var supportsUnitSearch: Bool {
        switch self {
        case .currency, .timeZone, .percentage, .tip, .numberBase:
            false
        default:
            true
        }
    }
}
