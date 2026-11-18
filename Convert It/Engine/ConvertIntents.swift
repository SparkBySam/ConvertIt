import AppIntents
import AppKit
import Foundation

/// Shared Quick-mode evaluation for Services, App Intents, and clipboard prefill.
enum QuickConvert {
    @MainActor
    static func evaluate(_ text: String) -> String? {
        let settings = AppController.settings
        let decimalPlaces = settings.resolvedDecimalPlaces

        switch QuickInputParser.parse(text) {
        case .conversion(let parsed):
            if parsed.fromUnit.isNumberBase, parsed.toUnit.isNumberBase {
                return ConversionEngine.convertNumberBase(
                    raw: String(format: "%.0f", parsed.value),
                    from: parsed.fromUnit,
                    to: parsed.toUnit
                )?.value
            }
            return ConversionEngine.convert(
                value: parsed.value,
                from: parsed.fromUnit,
                to: parsed.toUnit,
                dataSizeBinary: settings.dataSizeBinary,
                decimalPlaces: decimalPlaces
            )?.value
        case .numberBase(let raw, let from, let to):
            return ConversionEngine.convertNumberBase(raw: raw, from: from, to: to)?.value
        case .percentage(let mode, let a, let b):
            return CalculatorEngine.percentage(mode: mode, a: a, b: b, decimalPlaces: decimalPlaces)?.value
        case .tip(let bill, let percent, let split):
            return CalculatorEngine.tip(bill: bill, tipPercent: percent, split: split)?.value
        case .currency(let value, let from, let to):
            return settings.currencyRates.convert(
                value: value,
                from: from,
                to: to,
                decimalPlaces: decimalPlaces
            )?.value
        case .timeZone(let hour, let minute, let fromID, let toID):
            return ConversionEngine.convertTime(
                date: Date(),
                hour: hour,
                minute: minute,
                from: fromID,
                to: toID
            )?.value
        case nil:
            return nil
        }
    }

    /// Clipboard text that looks like a ConvertIt Quick query.
    static func parseableClipboardText() -> String? {
        guard let text = NSPasteboard.general.string(forType: .string)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty,
              text.count <= 200,
              QuickInputParser.parse(text) != nil else {
            return nil
        }
        return text
    }
}

struct ConvertQueryIntent: AppIntent {
    static var title: LocalizedStringResource = "Convert with ConvertIt"
    static var description = IntentDescription(
        "Convert a value using ConvertIt Quick syntax, like “45 lbs to kg” or “72f to c”."
    )

    @Parameter(title: "Query", description: "Example: 45 lbs to kg")
    var query: String

    static var parameterSummary: some ParameterSummary {
        Summary("Convert \(\.$query)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ConvertIntentError.emptyQuery
        }
        guard let result = QuickConvert.evaluate(trimmed) else {
            throw ConvertIntentError.couldNotParse
        }
        return .result(value: result, dialog: IntentDialog(stringLiteral: result))
    }
}

enum ConvertIntentError: Error, CustomLocalizedStringResourceConvertible {
    case emptyQuery
    case couldNotParse

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .emptyQuery:
            "Enter a conversion query."
        case .couldNotParse:
            "Couldn’t parse that conversion. Try “45 lbs to kg” or “72f to c”."
        }
    }
}

struct ConvertItShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ConvertQueryIntent(),
            phrases: [
                "Convert with \(.applicationName)",
                "Open a conversion in \(.applicationName)",
            ],
            shortTitle: "Convert",
            systemImageName: "arrow.left.arrow.right"
        )
    }
}
