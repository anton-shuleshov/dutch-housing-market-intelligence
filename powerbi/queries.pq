// Create three separate blank queries in Power Query Advanced Editor.
// FactHousing
let
    Source = Csv.Document(Web.Contents("https://raw.githubusercontent.com/anton-shuleshov/dutch-housing-market-intelligence/main/data/processed/v8_embedded_municipal_panel.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Names = {{"RegioS","RegionCode"},{"year","Year"},{"Koopsom (€)","SalePriceEUR"},{"Mediaan besteedbaar (k€)","IncomeEUR"},{"Huishoudens (x 1000)","Households"},{"Vergund totaal","AnnualPermits"},{"Vergund huur","RentalPermits"},{"Vergund koop","OwnerPermits"},{"Prijs/inkomen","PriceIncomeRatio"},{"Vergund per 1000 huishoudens","PermitsPer1000Households"},{"Model hypotheek (%)","MortgageBurdenPct"},{"Rentegevoeligheid 3,41–5% (pp)","RateSensitivityPP"}},
    Selected = Table.SelectColumns(Headers, List.Transform(Names, each _{0})),
    Renamed = Table.RenameColumns(Selected, Names),
    Clean = Table.ReplaceValue(Renamed,"NA",null,Replacer.ReplaceValue, List.Skip(Table.ColumnNames(Renamed),2)),
    Typed = Table.TransformColumnTypes(Clean, {{"RegionCode",type text},{"Year",Int64.Type}} & List.Transform(List.Skip(Table.ColumnNames(Clean),2), each {_,type number}),"en-US"),
    Scaled = Table.TransformColumns(Typed, {{"IncomeEUR", each _ * 1000, type number},{"Households", each _ * 1000,type number}})
in
    Scaled

// DimRegion (separate query)
let
    Source = Csv.Document(Web.Contents("https://raw.githubusercontent.com/anton-shuleshov/dutch-housing-market-intelligence/main/data/processed/v8_embedded_municipal_panel.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Headers = Table.PromoteHeaders(Source,[PromoteAllScalars=true]),
    Regions = Table.Distinct(Table.SelectColumns(Headers,{"RegioS","Gemeente"})),
    Names = Table.RenameColumns(Regions,{{"RegioS","RegionCode"},{"Gemeente","RegionName"}}),
    Typed = Table.TransformColumnTypes(Names,{{"RegionCode",type text},{"RegionName",type text}}),
    Types = Table.AddColumn(Typed,"RegionType",each if Text.StartsWith([RegionCode],"GM") then "Municipality" else if Text.StartsWith([RegionCode],"PV") then "Province" else "Country",type text)
in
    Types

// DimYear (separate query)
let
    Years = Table.Distinct(Table.SelectColumns(FactHousing,{"Year"})),
    Typed = Table.TransformColumnTypes(Years,{{"Year",Int64.Type}})
in
    Typed
