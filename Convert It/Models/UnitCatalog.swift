import Foundation

/// How a measurable unit maps to its category base (SI-like).
enum CatalogConversionKind: Hashable {
    /// `base = value * scale + offset`
    case affine(scale: Double, offset: Double)
    /// Bytes when `binary` is false use `decimalBytes`; when true use `binaryBytes` if set.
    case storage(decimalBytes: Double, binaryBytes: Double?)
    case fuelMPG
    case fuelL100
    case fuelKmPerL
    case numberBase(radix: Int)

    static func linear(_ scale: Double) -> CatalogConversionKind {
        .affine(scale: scale, offset: 0)
    }
}

struct CatalogUnit: Hashable, Identifiable {
    let id: String
    let category: ConversionCategory
    let displayName: String
    let symbol: String
    let aliases: [String]
    let kind: CatalogConversionKind
    let isPrimary: Bool

    var conversionUnit: ConversionUnit { .catalog(id) }
}

enum UnitCatalog {
    private static let allUnits: [CatalogUnit] = buildUnits()
    private static let byID: [String: CatalogUnit] = Dictionary(uniqueKeysWithValues: allUnits.map { ($0.id, $0) })

    static var all: [CatalogUnit] { allUnits }

    static func unit(id: String) -> CatalogUnit? {
        byID[id]
    }

    static func units(
        in category: ConversionCategory,
        primaryOnly: Bool = false,
        dataSizeBinary: Bool = false
    ) -> [CatalogUnit] {
        let filtered = allUnits.filter { entry in
            guard entry.category == category else { return false }
            if category == .dataSize {
                return matchesDataSizeListing(entry, binary: dataSizeBinary)
            }
            return true
        }
        if primaryOnly {
            return filtered.filter(\.isPrimary)
        }
        return filtered
    }

    static func search(query: String, category: ConversionCategory, dataSizeBinary: Bool = false) -> [CatalogUnit] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let pool = units(in: category, primaryOnly: false, dataSizeBinary: dataSizeBinary)
        guard !trimmed.isEmpty else { return pool }

        return pool.filter { entry in
            entry.displayName.lowercased().contains(trimmed)
                || entry.symbol.lowercased().contains(trimmed)
                || entry.id.lowercased().contains(trimmed)
                || entry.aliases.contains { $0.lowercased().contains(trimmed) }
        }
    }

    static func resolve(alias: String, in category: ConversionCategory? = nil) -> ConversionUnit? {
        let normalized = alias.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return nil }

        if category == .currency || category == nil {
            let code = normalized.uppercased()
            if CurrencyRateStore.supportedCodes.contains(code) {
                return .currency(code)
            }
            if category == .currency { return nil }
        }

        let pool: [CatalogUnit]
        if let category {
            pool = units(in: category, primaryOnly: false, dataSizeBinary: false)
                + (category == .dataSize ? units(in: .dataSize, primaryOnly: false, dataSizeBinary: true) : [])
        } else {
            pool = allUnits
        }

        // Prefer exact alias / symbol / name matches; longest alias first for ties.
        let exact = pool.filter { entry in
            entry.aliases.contains { $0.lowercased() == normalized }
                || entry.symbol.lowercased() == normalized
                || entry.displayName.lowercased() == normalized
                || entry.id.lowercased() == normalized
        }
        if let match = exact.max(by: { $0.aliases.map(\.count).max() ?? 0 < $1.aliases.map(\.count).max() ?? 0 }) {
            return match.conversionUnit
        }

        return nil
    }

    // MARK: - Conversion helpers

    static func toBase(value: Double, unit: CatalogUnit) -> Double? {
        switch unit.kind {
        case .affine(let scale, let offset):
            return value * scale + offset
        default:
            return nil
        }
    }

    static func fromBase(_ base: Double, unit: CatalogUnit) -> Double? {
        switch unit.kind {
        case .affine(let scale, let offset):
            guard scale != 0 else { return nil }
            return (base - offset) / scale
        default:
            return nil
        }
    }

    static func storageBytes(for unit: CatalogUnit, binary: Bool) -> Double? {
        guard case .storage(let decimalBytes, let binaryBytes) = unit.kind else { return nil }
        if binary, let binaryBytes { return binaryBytes }
        return decimalBytes
    }

    static func fuelKind(_ unit: CatalogUnit) -> CatalogConversionKind? {
        switch unit.kind {
        case .fuelMPG, .fuelL100, .fuelKmPerL: unit.kind
        default: nil
        }
    }

    static func numberBaseRadix(_ unit: CatalogUnit) -> Int? {
        if case .numberBase(let radix) = unit.kind { return radix }
        return nil
    }

    /// Linear multiply factor `from → to` when both are offset-free affine units.
    static func linearFactor(from: CatalogUnit, to: CatalogUnit) -> Double? {
        guard case .affine(let fromScale, let fromOffset) = from.kind,
              case .affine(let toScale, let toOffset) = to.kind,
              fromOffset == 0, toOffset == 0,
              toScale != 0 else {
            return nil
        }
        return fromScale / toScale
    }

    static func formulaText(from: ConversionUnit, to: ConversionUnit) -> String? {
        guard let fromEntry = from.catalogEntry, let toEntry = to.catalogEntry else { return nil }
        guard fromEntry.category == toEntry.category else { return nil }

        switch fromEntry.category {
        case .currency, .timeZone, .percentage, .tip, .numberBase, .fuelEconomy, .dataSize:
            return nil
        case .temperature:
            return temperatureFormula(from: fromEntry.id, to: toEntry.id)
        default:
            guard let factor = linearFactor(from: fromEntry, to: toEntry), fromEntry.id != toEntry.id else {
                return nil
            }
            return formatLinearFormula(factor)
        }
    }

    private static func formatLinearFormula(_ factor: Double) -> String {
        let inverse = 1 / factor
        let factorText = formatFormulaNumber(factor)
        let inverseText = formatFormulaNumber(inverse)

        if factor >= 1 {
            return "Formula · multiply by \(factorText)"
        }
        if inverse >= 1.05, abs(inverse - inverse.rounded()) < 0.000_5 || inverse >= 2 {
            return "Formula · divide by \(inverseText)"
        }
        return "Formula · multiply by \(factorText)"
    }

    private static func formatFormulaNumber(_ value: Double) -> String {
        let absValue = abs(value)
        if absValue >= 100 || absValue.rounded() == absValue {
            return String(format: "%.6g", value)
        }
        if absValue >= 1 {
            return String(format: "%.6g", value)
        }
        return String(format: "%.8g", value)
    }

    private static func temperatureFormula(from: String, to: String) -> String? {
        switch (from, to) {
        case ("celsius", "fahrenheit"): return "Formula · (°C × 9/5) + 32"
        case ("fahrenheit", "celsius"): return "Formula · (°F − 32) × 5/9"
        case ("celsius", "kelvin"): return "Formula · °C + 273.15"
        case ("kelvin", "celsius"): return "Formula · K − 273.15"
        case ("fahrenheit", "kelvin"): return "Formula · (°F − 32) × 5/9 + 273.15"
        case ("kelvin", "fahrenheit"): return "Formula · (K − 273.15) × 9/5 + 32"
        case ("celsius", "rankine"): return "Formula · (°C + 273.15) × 9/5"
        case ("rankine", "celsius"): return "Formula · (°R × 5/9) − 273.15"
        case ("fahrenheit", "rankine"): return "Formula · °F + 459.67"
        case ("rankine", "fahrenheit"): return "Formula · °R − 459.67"
        case ("kelvin", "rankine"): return "Formula · K × 9/5"
        case ("rankine", "kelvin"): return "Formula · °R × 5/9"
        default: return nil
        }
    }

    private static func matchesDataSizeListing(_ entry: CatalogUnit, binary: Bool) -> Bool {
        switch entry.id {
        case "bit", "byte":
            return true
        case "kilobytes", "megabytes", "gigabytes", "terabytes":
            return !binary
        case "kibibytes", "mebibytes", "gibibytes", "tebibytes":
            return binary
        default:
            // Extended prefixes follow the same binary/decimal split by id prefix.
            if entry.id.hasPrefix("kibi") || entry.id.hasPrefix("mebi") || entry.id.hasPrefix("gibi")
                || entry.id.hasPrefix("tebi") || entry.id.hasPrefix("pebi") {
                return binary
            }
            return !binary
        }
    }

    // MARK: - Catalog data

    private static func buildUnits() -> [CatalogUnit] {
        var units: [CatalogUnit] = []

        func add(
            _ id: String,
            _ category: ConversionCategory,
            _ name: String,
            _ symbol: String,
            _ aliases: [String],
            _ kind: CatalogConversionKind,
            primary: Bool = true
        ) {
            units.append(
                CatalogUnit(
                    id: id,
                    category: category,
                    displayName: name,
                    symbol: symbol,
                    aliases: aliases,
                    kind: kind,
                    isPrimary: primary
                )
            )
        }

        // Temperature — base Kelvin. base = value * scale + offset
        add("fahrenheit", .temperature, "°F", "°F", ["f", "fahrenheit", "°f", "degf"], .affine(scale: 5.0 / 9.0, offset: 273.15 - 32 * 5.0 / 9.0))
        add("celsius", .temperature, "°C", "°C", ["c", "celsius", "°c", "degc"], .affine(scale: 1, offset: 273.15))
        add("kelvin", .temperature, "Kelvin", "K", ["k", "kelvin"], .linear(1))
        add("rankine", .temperature, "Rankine", "°R", ["r", "rankine", "°r", "degr"], .affine(scale: 5.0 / 9.0, offset: 0))

        // Length / Distance — base meters
        add("miles", .distance, "Miles", "mi", ["mi", "mile", "miles"], .linear(1609.344))
        add("kilometers", .distance, "Kilometers", "km", ["km", "kilometer", "kilometers", "kilometre", "kilometres"], .linear(1000))
        add("meters", .distance, "Meters", "m", ["m", "meter", "meters", "metre", "metres"], .linear(1))
        add("centimeters", .distance, "Centimeters", "cm", ["cm", "centimeter", "centimeters", "centimetre", "centimetres"], .linear(0.01))
        add("millimeters", .distance, "Millimeters", "mm", ["mm", "millimeter", "millimeters", "millimetre", "millimetres"], .linear(0.001))
        add("micrometers", .distance, "Micrometers", "µm", ["um", "µm", "micrometer", "micrometers", "micron", "microns"], .linear(1e-6))
        add("yards", .distance, "Yards", "yd", ["yd", "yard", "yards"], .linear(0.9144))
        add("feet", .distance, "Feet", "ft", ["ft", "foot", "feet"], .linear(0.3048))
        add("inches", .distance, "Inches", "in", ["in", "inch", "inches"], .linear(0.0254))
        add("nauticalMiles", .distance, "Nautical Miles", "nmi", ["nmi", "nm", "nautical mile", "nautical miles"], .linear(1852))
        // Extended
        add("fathoms", .distance, "Fathoms", "fathom", ["fathom", "fathoms"], .linear(1.8288), primary: false)
        add("furlongs", .distance, "Furlongs", "fur", ["fur", "furlong", "furlongs"], .linear(201.168), primary: false)
        add("hands", .distance, "Hands", "hh", ["hand", "hands", "hh"], .linear(0.1016), primary: false)
        add("lightYears", .distance, "Light-years", "ly", ["ly", "light year", "light years", "light-year", "light-years"], .linear(9.4607304725808e15), primary: false)
        add("astronomicalUnits", .distance, "Astronomical Units", "au", ["au", "astronomical unit", "astronomical units"], .linear(149_597_870_700), primary: false)

        // Mass / Weight — base grams
        add("pounds", .weight, "Pounds", "lbs", ["lb", "lbs", "pound", "pounds"], .linear(453.59237))
        add("kilograms", .weight, "Kilograms", "kg", ["kg", "kilogram", "kilograms"], .linear(1000))
        add("ounces", .weight, "Ounces", "oz", ["oz", "ounce", "ounces"], .linear(28.349523125))
        add("grams", .weight, "Grams", "g", ["g", "gram", "grams"], .linear(1))
        add("milligrams", .weight, "Milligrams", "mg", ["mg", "milligram", "milligrams"], .linear(0.001))
        add("micrograms", .weight, "Micrograms", "µg", ["ug", "µg", "mcg", "microgram", "micrograms"], .linear(1e-6))
        add("stones", .weight, "Stones", "st", ["st", "stone", "stones"], .linear(6350.29318))
        add("metricTons", .weight, "Metric Tons", "t", ["t", "tonne", "tonnes", "metric ton", "metric tons", "mt"], .linear(1_000_000))
        add("shortTons", .weight, "US Tons", "ton", ["ton", "tons", "us ton", "us tons", "short ton", "short tons"], .linear(907_184.74))
        add("longTons", .weight, "Long Tons", "long ton", ["long ton", "long tons", "imperial ton", "imperial tons", "uk ton"], .linear(1_016_046.9088))
        add("carats", .weight, "Carats", "ct", ["ct", "carat", "carats"], .linear(0.2))
        // Extended
        add("troyOunces", .weight, "Troy Ounces", "oz t", ["ozt", "oz t", "troy ounce", "troy ounces"], .linear(31.1034768), primary: false)
        add("grains", .weight, "Grains", "gr", ["gr", "grain", "grains"], .linear(0.06479891), primary: false)
        add("slugs", .weight, "Slugs", "slug", ["slug", "slugs"], .linear(14593.903), primary: false)

        // Volume — base milliliters
        add("cups", .volume, "Cups", "cup", ["cup", "cups"], .linear(236.5882365))
        add("milliliters", .volume, "Milliliters", "ml", ["ml", "milliliter", "milliliters", "millilitre", "millilitres"], .linear(1))
        add("liters", .volume, "Liters", "L", ["l", "liter", "liters", "litre", "litres"], .linear(1000))
        add("fluidOunces", .volume, "Fluid Ounces", "fl oz", ["fl oz", "floz", "fl.oz", "fluid oz", "fluid ounce", "fluid ounces"], .linear(29.5735295625))
        add("tablespoons", .volume, "Tablespoons", "tbsp", ["tbsp", "tablespoon", "tablespoons"], .linear(14.78676478125))
        add("teaspoons", .volume, "Teaspoons", "tsp", ["tsp", "teaspoon", "teaspoons"], .linear(4.92892159375))
        add("usGallons", .volume, "US Gallons", "gal", ["gal", "gallon", "gallons", "us gal", "us gallon", "us gallons"], .linear(3785.411784))
        add("usQuarts", .volume, "US Quarts", "qt", ["qt", "quart", "quarts", "us qt", "us quart"], .linear(946.352946))
        add("usPints", .volume, "US Pints", "pt", ["pt", "pint", "pints", "us pt", "us pint"], .linear(473.176473))
        add("imperialGallons", .volume, "Imperial Gallons", "imp gal", ["imp gal", "imperial gallon", "imperial gallons", "uk gallon", "uk gal"], .linear(4546.09))
        add("imperialPints", .volume, "Imperial Pints", "imp pt", ["imp pt", "imperial pint", "imperial pints", "uk pint"], .linear(568.26125))
        add("cubicMeters", .volume, "Cubic Meters", "m³", ["m3", "m³", "cubic meter", "cubic meters", "cubic metre", "cubic metres"], .linear(1_000_000))
        add("cubicCentimeters", .volume, "Cubic Centimeters", "cm³", ["cm3", "cm³", "cc", "cubic centimeter", "cubic centimeters"], .linear(1))
        add("cubicInches", .volume, "Cubic Inches", "in³", ["in3", "in³", "cu in", "cubic inch", "cubic inches"], .linear(16.387064))
        add("cubicFeet", .volume, "Cubic Feet", "ft³", ["ft3", "ft³", "cu ft", "cubic foot", "cubic feet"], .linear(28_316.846592))
        // Extended
        add("acreFeet", .volume, "Acre-feet", "ac ft", ["acre foot", "acre feet", "acre-foot", "acre-feet", "ac-ft"], .linear(1_233_481_837.54752), primary: false)
        add("oilBarrels", .volume, "Oil Barrels", "bbl", ["bbl", "barrel", "barrels", "oil barrel", "oil barrels"], .linear(158_987.294928), primary: false)

        // Speed — base m/s
        add("milesPerHour", .speed, "mph", "mph", ["mph", "mi/h", "mile per hour", "miles per hour"], .linear(0.44704))
        add("kilometersPerHour", .speed, "km/h", "km/h", ["km/h", "kmh", "kph", "kmph", "kilometer per hour", "kilometers per hour"], .linear(1.0 / 3.6))
        add("knots", .speed, "Knots", "kn", ["kn", "knot", "knots", "kt"], .linear(0.514444))
        add("metersPerSecond", .speed, "m/s", "m/s", ["m/s", "mps", "meter per second", "meters per second", "metre per second"], .linear(1))
        add("feetPerSecond", .speed, "ft/s", "ft/s", ["ft/s", "fps", "foot per second", "feet per second"], .linear(0.3048))

        // Area — base m²
        add("squareFeet", .area, "Square Feet", "ft²", ["ft2", "ft²", "sqft", "sq ft", "square foot", "square feet"], .linear(0.09290304))
        add("squareMeters", .area, "Square Meters", "m²", ["m2", "m²", "sqm", "sq m", "square meter", "square meters", "square metre", "square metres"], .linear(1))
        add("acres", .area, "Acres", "ac", ["ac", "acre", "acres"], .linear(4046.8564224))
        add("hectares", .area, "Hectares", "ha", ["ha", "hectare", "hectares"], .linear(10_000))
        add("squareInches", .area, "Square Inches", "in²", ["in2", "in²", "sq in", "square inch", "square inches"], .linear(0.00064516))
        add("squareYards", .area, "Square Yards", "yd²", ["yd2", "yd²", "sq yd", "square yard", "square yards"], .linear(0.83612736))
        add("squareKilometers", .area, "Square Kilometers", "km²", ["km2", "km²", "sq km", "square kilometer", "square kilometers"], .linear(1_000_000))
        add("squareMiles", .area, "Square Miles", "mi²", ["mi2", "mi²", "sq mi", "square mile", "square miles"], .linear(2_589_988.110336))

        // Pressure — base Pa
        add("psi", .pressure, "PSI", "psi", ["psi", "pounds per square inch"], .linear(6894.757293168))
        add("bar", .pressure, "Bar", "bar", ["bar", "bars"], .linear(100_000))
        add("kilopascals", .pressure, "kPa", "kPa", ["kpa", "kilopascal", "kilopascals"], .linear(1000))
        add("pascals", .pressure, "Pascals", "Pa", ["pa", "pascal", "pascals"], .linear(1))
        add("atmospheres", .pressure, "Atmospheres", "atm", ["atm", "atmosphere", "atmospheres"], .linear(101_325))
        add("mmHg", .pressure, "mmHg", "mmHg", ["mmhg", "torr", "millimeter of mercury", "millimeters of mercury"], .linear(133.322387415))
        add("inHg", .pressure, "inHg", "inHg", ["inhg", "inch of mercury", "inches of mercury"], .linear(3386.389))
        add("millibars", .pressure, "Millibars", "mbar", ["mbar", "millibar", "millibars", "mb"], .linear(100))

        // Energy — base joules
        add("kilowattHours", .energy, "kWh", "kWh", ["kwh", "kilowatt hour", "kilowatt hours", "kilowatt-hour"], .linear(3_600_000))
        add("megajoules", .energy, "MJ", "MJ", ["mj", "megajoule", "megajoules"], .linear(1_000_000))
        add("kilocalories", .energy, "kcal", "kcal", ["kcal", "kilocalorie", "kilocalories", "calorie", "calories"], .linear(4184))
        add("joules", .energy, "Joules", "J", ["j", "joule", "joules"], .linear(1))
        add("kilojoules", .energy, "Kilojoules", "kJ", ["kj", "kilojoule", "kilojoules"], .linear(1000))
        add("calories", .energy, "Calories (cal)", "cal", ["cal", "small calorie", "small calories"], .linear(4.184))
        add("btu", .energy, "BTU", "BTU", ["btu", "british thermal unit", "british thermal units"], .linear(1055.05585262))
        add("wattHours", .energy, "Watt-hours", "Wh", ["wh", "watt hour", "watt hours", "watt-hour"], .linear(3600))

        // Power — base watts
        add("watts", .power, "Watts", "W", ["w", "watt", "watts"], .linear(1))
        add("milliwatts", .power, "Milliwatts", "mW", ["mw", "milliwatt", "milliwatts"], .linear(0.001))
        add("kilowatts", .power, "Kilowatts", "kW", ["kw", "kilowatt", "kilowatts"], .linear(1000))
        add("horsepower", .power, "Horsepower", "hp", ["hp", "bhp", "horsepower", "mechanical hp"], .linear(745.6998715822702))
        add("metricHorsepower", .power, "Metric HP (PS)", "PS", ["ps", "cv", "metric hp", "metric horsepower"], .linear(735.49875))

        // Angle — base radians
        add("degrees", .angle, "Degrees", "°", ["deg", "degree", "degrees", "°"], .linear(.pi / 180))
        add("radians", .angle, "Radians", "rad", ["rad", "radian", "radians"], .linear(1))
        add("arcminutes", .angle, "Arcminutes", "′", ["arcmin", "arcminute", "arcminutes", "'"], .linear(.pi / 10_800))
        add("arcseconds", .angle, "Arcseconds", "″", ["arcsec", "arcsecond", "arcseconds", "\""], .linear(.pi / 648_000))
        add("turns", .angle, "Turns", "turn", ["turn", "turns", "rev", "revolution", "revolutions"], .linear(2 * .pi))

        // Frequency — base Hz
        add("hertz", .frequency, "Hertz", "Hz", ["hz", "hertz"], .linear(1))
        add("kilohertz", .frequency, "Kilohertz", "kHz", ["khz", "kilohertz"], .linear(1_000))
        add("megahertz", .frequency, "Megahertz", "MHz", ["mhz", "megahertz"], .linear(1_000_000))
        add("gigahertz", .frequency, "Gigahertz", "GHz", ["ghz", "gigahertz"], .linear(1_000_000_000))

        // Fuel economy — special
        add("milesPerGallon", .fuelEconomy, "MPG", "mpg", ["mpg", "mile per gallon", "miles per gallon", "mi/gal"], .fuelMPG)
        add("litersPer100Km", .fuelEconomy, "L/100km", "L/100km", ["l/100km", "l100km", "liters per 100km", "litres per 100km", "lp100"], .fuelL100)
        add("kilometersPerLiter", .fuelEconomy, "km/L", "km/L", ["km/l", "kml", "kilometer per liter", "kilometers per liter", "km per liter"], .fuelKmPerL)

        // Time — base seconds
        add("milliseconds", .duration, "Milliseconds", "ms", ["ms", "millisecond", "milliseconds"], .linear(0.001))
        add("seconds", .duration, "Seconds", "s", ["s", "sec", "second", "seconds"], .linear(1))
        add("minutes", .duration, "Minutes", "min", ["min", "mins", "minute", "minutes"], .linear(60))
        add("hours", .duration, "Hours", "h", ["h", "hr", "hrs", "hour", "hours"], .linear(3600))
        add("days", .duration, "Days", "d", ["d", "day", "days"], .linear(86_400))
        add("weeks", .duration, "Weeks", "wk", ["wk", "wks", "week", "weeks"], .linear(604_800))
        add("years", .duration, "Years", "yr", ["yr", "yrs", "year", "years", "annum"], .linear(31_557_600)) // Julian year

        // Force — base newtons
        add("newtons", .force, "Newtons", "N", ["n", "newton", "newtons"], .linear(1))
        add("poundsForce", .force, "Pounds-force", "lbf", ["lbf", "pound force", "pounds force", "pound-force"], .linear(4.4482216152605))
        add("kilogramsForce", .force, "Kilograms-force", "kgf", ["kgf", "kilogram force", "kilograms force", "kilogram-force", "kp"], .linear(9.80665))

        // Number bases
        add("decimalBase", .numberBase, "Decimal", "dec", ["dec", "decimal", "base10", "base 10"], .numberBase(radix: 10))
        add("binaryBase", .numberBase, "Binary", "bin", ["bin", "binary", "base2", "base 2"], .numberBase(radix: 2))
        add("octalBase", .numberBase, "Octal", "oct", ["oct", "octal", "base8", "base 8"], .numberBase(radix: 8))
        add("hexadecimalBase", .numberBase, "Hexadecimal", "hex", ["hex", "hexadecimal", "base16", "base 16"], .numberBase(radix: 16))

        // Digital storage — base bytes (decimalBytes / optional binaryBytes)
        add("bit", .dataSize, "Bits", "bit", ["bit", "bits"], .storage(decimalBytes: 0.125, binaryBytes: 0.125))
        add("byte", .dataSize, "Bytes", "B", ["byte", "bytes"], .storage(decimalBytes: 1, binaryBytes: 1))
        add("kilobytes", .dataSize, "KB", "KB", ["kb", "kilobyte", "kilobytes"], .storage(decimalBytes: 1_000, binaryBytes: nil))
        add("megabytes", .dataSize, "MB", "MB", ["mb", "megabyte", "megabytes"], .storage(decimalBytes: 1_000_000, binaryBytes: nil))
        add("gigabytes", .dataSize, "GB", "GB", ["gb", "gigabyte", "gigabytes"], .storage(decimalBytes: 1_000_000_000, binaryBytes: nil))
        add("terabytes", .dataSize, "TB", "TB", ["tb", "terabyte", "terabytes"], .storage(decimalBytes: 1_000_000_000_000, binaryBytes: nil))
        add("kibibytes", .dataSize, "KiB", "KiB", ["kib", "kibibyte", "kibibytes"], .storage(decimalBytes: 1024, binaryBytes: 1024))
        add("mebibytes", .dataSize, "MiB", "MiB", ["mib", "mebibyte", "mebibytes"], .storage(decimalBytes: 1_048_576, binaryBytes: 1_048_576))
        add("gibibytes", .dataSize, "GiB", "GiB", ["gib", "gibibyte", "gibibytes"], .storage(decimalBytes: 1_073_741_824, binaryBytes: 1_073_741_824))
        add("tebibytes", .dataSize, "TiB", "TiB", ["tib", "tebibyte", "tebibytes"], .storage(decimalBytes: 1_099_511_627_776, binaryBytes: 1_099_511_627_776))

        return units
    }
}
