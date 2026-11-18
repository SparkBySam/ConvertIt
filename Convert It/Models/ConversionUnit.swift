import Foundation

enum ConversionUnit: Hashable, Identifiable {
    case catalog(String)
    case currency(String)
    case timeZone(String)

    // MARK: - Well-known units (stable IDs match catalog + legacy restore data)

    static let fahrenheit = Self.catalog("fahrenheit")
    static let celsius = Self.catalog("celsius")
    static let kelvin = Self.catalog("kelvin")
    static let rankine = Self.catalog("rankine")

    static let miles = Self.catalog("miles")
    static let kilometers = Self.catalog("kilometers")
    static let meters = Self.catalog("meters")
    static let centimeters = Self.catalog("centimeters")
    static let millimeters = Self.catalog("millimeters")
    static let micrometers = Self.catalog("micrometers")
    static let yards = Self.catalog("yards")
    static let feet = Self.catalog("feet")
    static let inches = Self.catalog("inches")
    static let nauticalMiles = Self.catalog("nauticalMiles")

    static let pounds = Self.catalog("pounds")
    static let kilograms = Self.catalog("kilograms")
    static let ounces = Self.catalog("ounces")
    static let grams = Self.catalog("grams")
    static let milligrams = Self.catalog("milligrams")
    static let micrograms = Self.catalog("micrograms")
    static let stones = Self.catalog("stones")
    static let metricTons = Self.catalog("metricTons")
    static let shortTons = Self.catalog("shortTons")
    static let longTons = Self.catalog("longTons")
    static let carats = Self.catalog("carats")

    static let cups = Self.catalog("cups")
    static let milliliters = Self.catalog("milliliters")
    static let liters = Self.catalog("liters")
    static let fluidOunces = Self.catalog("fluidOunces")
    static let tablespoons = Self.catalog("tablespoons")
    static let teaspoons = Self.catalog("teaspoons")
    static let usGallons = Self.catalog("usGallons")
    static let usQuarts = Self.catalog("usQuarts")
    static let usPints = Self.catalog("usPints")
    static let imperialGallons = Self.catalog("imperialGallons")
    static let imperialPints = Self.catalog("imperialPints")
    static let cubicMeters = Self.catalog("cubicMeters")
    static let cubicCentimeters = Self.catalog("cubicCentimeters")
    static let cubicInches = Self.catalog("cubicInches")
    static let cubicFeet = Self.catalog("cubicFeet")

    static let bit = Self.catalog("bit")
    static let byte = Self.catalog("byte")
    static let kilobytes = Self.catalog("kilobytes")
    static let megabytes = Self.catalog("megabytes")
    static let gigabytes = Self.catalog("gigabytes")
    static let terabytes = Self.catalog("terabytes")
    static let kibibytes = Self.catalog("kibibytes")
    static let mebibytes = Self.catalog("mebibytes")
    static let gibibytes = Self.catalog("gibibytes")
    static let tebibytes = Self.catalog("tebibytes")

    static let milesPerHour = Self.catalog("milesPerHour")
    static let kilometersPerHour = Self.catalog("kilometersPerHour")
    static let knots = Self.catalog("knots")
    static let metersPerSecond = Self.catalog("metersPerSecond")
    static let feetPerSecond = Self.catalog("feetPerSecond")

    static let squareFeet = Self.catalog("squareFeet")
    static let squareMeters = Self.catalog("squareMeters")
    static let acres = Self.catalog("acres")
    static let hectares = Self.catalog("hectares")
    static let squareInches = Self.catalog("squareInches")
    static let squareYards = Self.catalog("squareYards")
    static let squareKilometers = Self.catalog("squareKilometers")
    static let squareMiles = Self.catalog("squareMiles")

    static let psi = Self.catalog("psi")
    static let bar = Self.catalog("bar")
    static let kilopascals = Self.catalog("kilopascals")
    static let pascals = Self.catalog("pascals")
    static let atmospheres = Self.catalog("atmospheres")
    static let mmHg = Self.catalog("mmHg")
    static let inHg = Self.catalog("inHg")
    static let millibars = Self.catalog("millibars")

    static let kilowattHours = Self.catalog("kilowattHours")
    static let megajoules = Self.catalog("megajoules")
    static let kilocalories = Self.catalog("kilocalories")
    static let joules = Self.catalog("joules")
    static let kilojoules = Self.catalog("kilojoules")
    static let calories = Self.catalog("calories")
    static let btu = Self.catalog("btu")
    static let wattHours = Self.catalog("wattHours")

    static let watts = Self.catalog("watts")
    static let milliwatts = Self.catalog("milliwatts")
    static let kilowatts = Self.catalog("kilowatts")
    static let horsepower = Self.catalog("horsepower")
    static let metricHorsepower = Self.catalog("metricHorsepower")

    static let degrees = Self.catalog("degrees")
    static let radians = Self.catalog("radians")
    static let arcminutes = Self.catalog("arcminutes")
    static let arcseconds = Self.catalog("arcseconds")
    static let turns = Self.catalog("turns")

    static let hertz = Self.catalog("hertz")
    static let kilohertz = Self.catalog("kilohertz")
    static let megahertz = Self.catalog("megahertz")
    static let gigahertz = Self.catalog("gigahertz")

    static let decimalBase = Self.catalog("decimalBase")
    static let binaryBase = Self.catalog("binaryBase")
    static let octalBase = Self.catalog("octalBase")
    static let hexadecimalBase = Self.catalog("hexadecimalBase")

    static let milesPerGallon = Self.catalog("milesPerGallon")
    static let litersPer100Km = Self.catalog("litersPer100Km")
    static let kilometersPerLiter = Self.catalog("kilometersPerLiter")

    static let milliseconds = Self.catalog("milliseconds")
    static let seconds = Self.catalog("seconds")
    static let minutes = Self.catalog("minutes")
    static let hours = Self.catalog("hours")
    static let days = Self.catalog("days")
    static let weeks = Self.catalog("weeks")
    static let years = Self.catalog("years")

    static let newtons = Self.catalog("newtons")
    static let poundsForce = Self.catalog("poundsForce")
    static let kilogramsForce = Self.catalog("kilogramsForce")

    // MARK: - Identity / display

    var id: String {
        switch self {
        case .catalog(let unitID):
            unitID
        case .currency(let code):
            "currency-\(code)"
        case .timeZone(let identifier):
            "tz-\(identifier)"
        }
    }

    var catalogEntry: CatalogUnit? {
        guard case .catalog(let unitID) = self else { return nil }
        return UnitCatalog.unit(id: unitID)
    }

    var label: String {
        if let entry = catalogEntry { return entry.displayName }
        switch self {
        case .currency(let code): return code
        case .timeZone(let identifier):
            return TimeZone(identifier: identifier)?.abbreviation() ?? identifier
        case .catalog(let unitID):
            return unitID
        }
    }

    var shortLabel: String {
        if let entry = catalogEntry { return entry.symbol }
        switch self {
        case .currency(let code): return code
        case .timeZone(let identifier):
            return TimeZone(identifier: identifier)?.abbreviation() ?? identifier
        case .catalog(let unitID):
            return unitID
        }
    }

    var currencyCode: String? {
        if case .currency(let code) = self { return code }
        return nil
    }

    var isNumberBase: Bool {
        catalogEntry.flatMap { UnitCatalog.numberBaseRadix($0) } != nil
    }

    var numberBaseRadix: Int? {
        catalogEntry.flatMap { UnitCatalog.numberBaseRadix($0) }
    }

    var aliases: [String] {
        if let entry = catalogEntry { return entry.aliases }
        switch self {
        case .currency(let code):
            return [code.lowercased(), code.uppercased()]
        case .timeZone(let identifier):
            var names = [identifier.lowercased()]
            if let tz = TimeZone(identifier: identifier) {
                names.append(tz.abbreviation()?.lowercased() ?? "")
            }
            return names.filter { !$0.isEmpty }
        case .catalog:
            return []
        }
    }

    var category: ConversionCategory? {
        if let entry = catalogEntry { return entry.category }
        switch self {
        case .currency: return .currency
        case .timeZone: return .timeZone
        case .catalog: return nil
        }
    }

    static func resolve(alias: String, in category: ConversionCategory? = nil) -> ConversionUnit? {
        UnitCatalog.resolve(alias: alias, in: category)
    }
}
