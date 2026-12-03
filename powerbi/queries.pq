// Manual reference: create three separate queries, one per named block.
// Matches the generated model.bim import expressions; units already scaled in the CSV export.

// FactHousing
let
    Source = Csv.Document(Web.Contents("https://raw.githubusercontent.com/anton-shuleshov/dutch-housing-market-intelligence/main/powerbi/data/FactHousing.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Clean = Table.ReplaceValue(Headers,"",null,Replacer.ReplaceValue,Table.ColumnNames(Headers)),
    Typed = Table.TransformColumnTypes(Clean, {{"RegionCode",type text},{"Year",Int64.Type},{"SalePriceEUR",type number},{"IncomeEUR",type number},{"Households",type number},{"AnnualPermits",type number},{"RentalPermits",type number},{"OwnerPermits",type number},{"PriceIncomeRatio",type number},{"PermitsPer1000Households",type number},{"MortgageBurdenPct",type number},{"RateSensitivityPP",type number}},"en-US")
in Typed

// DimRegion
let
    Source = Csv.Document(Web.Contents("https://raw.githubusercontent.com/anton-shuleshov/dutch-housing-market-intelligence/main/powerbi/data/DimRegion.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Clean = Table.ReplaceValue(Headers,"",null,Replacer.ReplaceValue,Table.ColumnNames(Headers)),
    Typed = Table.TransformColumnTypes(Clean, {{"RegionCode",type text},{"RegionName",type text},{"RegionType",type text}},"en-US")
in Typed

// DimYear
let
    Source = Csv.Document(Web.Contents("https://raw.githubusercontent.com/anton-shuleshov/dutch-housing-market-intelligence/main/powerbi/data/DimYear.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Clean = Table.ReplaceValue(Headers,"",null,Replacer.ReplaceValue,Table.ColumnNames(Headers)),
    Typed = Table.TransformColumnTypes(Clean, {{"Year",Int64.Type}},"en-US")
in Typed
