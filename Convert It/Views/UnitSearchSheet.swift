import SwiftUI

/// Searchable extended-unit list used by Guided mode (inline panel).
struct UnitSearchResults: View {
    let category: ConversionCategory
    let dataSizeBinary: Bool
    @Binding var query: String
    let onSelect: (ConversionUnit) -> Void

    private var results: [CatalogUnit] {
        UnitCatalog.search(query: query, category: category, dataSizeBinary: dataSizeBinary)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search units", text: $query)
                .convertItTextFieldStyle()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(results.prefix(12)) { entry in
                        Button {
                            onSelect(entry.conversionUnit)
                        } label: {
                            HStack {
                                Text(entry.displayName)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(entry.symbol)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !entry.isPrimary {
                                    Text("···")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .contentShape(Rectangle())
                            .padding(.vertical, 4)
                            .padding(.horizontal, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxHeight: 140)
        }
        .padding(8)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
    }
}
