"""Generate editable Power BI Desktop PBIP source from the validated CSV model.

The generated project uses public GitHub CSVs; native rendering/refresh must
be checked in Power BI Desktop for Windows before release.
"""
import csv
import json
from pathlib import Path
from uuid import uuid5, NAMESPACE_URL

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "powerbi" / "Housing"
URL = "https://raw.githubusercontent.com/anton-shuleshov/dutch-housing-market-intelligence/main/powerbi/data/"
SCHEMA = "https://developer.microsoft.com/json-schemas/fabric/item/report/"
REPORT = OUT / "Housing.Report"
DEFINITION = REPORT / "definition"
MODEL = OUT / "Housing.SemanticModel"

def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n",
                    encoding="utf-8")

def uid(text):
    return str(uuid5(NAMESPACE_URL, "housing-intelligence/" + text))

def table(name):
    with (ROOT / "powerbi/data" / (name + ".csv")).open(encoding="utf-8") as file:
        fields = next(csv.reader(file))
    text_fields = {"RegionCode","RegionName","RegionType"}
    columns = []
    m_types = []
    for field in fields:
        typ = "string" if field in text_fields else "int64" if field == "Year" else "double"
        m_type = "type text" if typ == "string" else "Int64.Type" if typ == "int64" else "type number"
        columns.append({"name":field, "dataType":typ, "sourceColumn":field,
                        "summarizeBy":"none", "lineageTag":uid(name+"/"+field)})
        m_types.append('{"' + field + '",' + m_type + '}')
    expression = [
        "let",
        '    Source = Csv.Document(Web.Contents("' + URL + name + '.csv"), [Delimiter=",", Encoding=65001, QuoteStyle=QuoteStyle.Csv]),',
        "    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),",
        '    Clean = Table.ReplaceValue(Headers,"",null,Replacer.ReplaceValue,Table.ColumnNames(Headers)),',
        "    Typed = Table.TransformColumnTypes(Clean, {" + ",".join(m_types) + '},"en-US")',
        "in Typed"
    ]
    return {"name":name, "lineageTag":uid(name), "columns":columns,
            "partitions":[{"name":name, "mode":"import",
                           "source":{"type":"m","expression":expression}}]}

fact = table("FactHousing")
dims = [table("DimRegion"), table("DimYear")]
measures = []
# Parse the documented DAX source, preserving multi-line expressions.
blocks = (ROOT / "powerbi/measures.dax").read_text(encoding="utf-8").split("\n\n")
formats = {"Sale Price EUR":"€#,0","Median Household Income EUR":"€#,0",
           "Price to Income":"0.0","National Price to Income":"0.0",
           "Affordability Gap vs NL":"0.0","Annual Permits":"#,0",
           "Permits per 1000 Households":"0.0","Mortgage Burden %":"0.0%",
           "Rate Sensitivity PP":"0.0","Price Change vs 2015 %":"0.0%"}
for block in blocks:
    lines = [line for line in block.splitlines() if not line.startswith("//")]
    if not lines:
        continue
    name, expr = "\n".join(lines).split("=", 1)
    name = name.strip()
    measures.append({"name":name,"expression":expr.strip(),
                     "formatString":formats.get(name,"0.0"),"lineageTag":uid(name)})
fact["measures"] = measures
relationships = [{"name":uid("rel"+dim), "fromTable":"FactHousing","fromColumn":key,
                  "toTable":dim,"toColumn":key,"crossFilteringBehavior":"oneDirection"}
                 for dim,key in [("DimRegion","RegionCode"),("DimYear","Year")]]
save(MODEL/"definition.pbism", {"version":"1.0","settings":{}})
save(MODEL/"model.bim", {"name":"Housing","compatibilityLevel":1550,
     "model":{"culture":"en-US","defaultPowerBIDataSourceVersion":"powerBI_V3",
              "tables":[fact,*dims],"relationships":relationships,
              "annotations":[{"name":"PBI_QueryOrder","value":json.dumps(["FactHousing","DimRegion","DimYear"])}]}})
save(OUT/"Housing.pbip", {"version":"1.0","artifacts":[{"report":{"path":"Housing.Report"}}],
                          "settings":{"enableAutoRecovery":True}})
save(REPORT/"definition.pbir", {"version":"4.0","datasetReference":{"byPath":{"path":"../Housing.SemanticModel"}}})
save(DEFINITION/"version.json", {"$schema":SCHEMA+"definition/versionMetadata/1.0.0/schema.json","version":"2.0.0"})
# Include required report resource and stable Fabric item metadata.
for folder, item_type, display in [(REPORT,"Report","Housing"),(MODEL,"SemanticModel","Housing")]:
    save(folder/".platform", {"$schema":"https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
         "metadata":{"type":item_type,"displayName":display},
         "config":{"version":"2.0","logicalId":uid(item_type)}})
base_theme=json.loads((ROOT/"powerbi"/"resources"/"CY26SU05.json").read_text(encoding="utf-8"))
save(REPORT/"StaticResources"/"SharedResources"/"BaseThemes"/"CY26SU05.json",base_theme)
save(DEFINITION/"report.json", {"$schema":SCHEMA+"definition/report/3.3.0/schema.json",
     "themeCollection":{"baseTheme":{"name":"CY26SU05",
         "reportVersionAtImport":{"visual":"2.9.0","report":"3.3.0","page":"2.3.1"},
         "type":"SharedResources"}},
     "resourcePackages":[{"name":"SharedResources","type":"SharedResources","items":[
         {"name":"CY26SU05","path":"BaseThemes/CY26SU05.json","type":"BaseTheme"}]}]})
def field(entity, prop, kind="Column"):
    return {"field":{kind:{"Expression":{"SourceRef":{"Entity":entity}},"Property":prop}},
            "queryRef":entity+"."+prop,"nativeQueryRef":prop,"active":True}
def measure(name):
    return field("FactHousing",name,"Measure")
def visual(page, number, kind, x,y,w,h, roles):
    name = uid(page+str(number)).replace("-","")[:20]
    obj = {"$schema":SCHEMA+"definition/visualContainer/2.9.0/schema.json",
           "name":name,"position":{"x":x,"y":y,"width":w,"height":h,"z":number*1000,
                                    "tabOrder":number*1000},
           "visual":{"visualType":kind,"query":{"queryState":{
               role:{"projections":fields} for role,fields in roles.items()}},
               "drillFilterOtherVisuals":True}}
    save(DEFINITION/"pages"/page/"visuals"/name/"visual.json",obj)
def page(name,label):
    key = uid(name).replace("-","")[:20]
    save(DEFINITION/"pages"/key/"page.json", {
        "$schema":SCHEMA+"definition/page/2.1.0/schema.json","name":key,
        "displayName":label,"displayOption":"FitToPage","height":720,"width":1280})
    return key
def slicer(p,n,entity,prop,x,y,w,h):
    visual(p,n,"slicer",x,y,w,h,{"Values":[field(entity,prop)]})
overview = page("overview","Market overview")
slicer(overview,1,"DimRegion","RegionName",20,20,360,120)
slicer(overview,2,"DimYear","Year",400,20,300,120)
for n,name in enumerate(["Sale Price EUR","Median Household Income EUR","Price to Income",
                          "Permits per 1000 Households","Mortgage Burden %","Rate Sensitivity PP"],3):
    i=n-3
    visual(overview,n,"cardVisual",20+(i%3)*415,165+(i//3)*260,395,240,{"Data":[measure(name)]})
trend = page("trend","Historical trends")
slicer(trend,1,"DimRegion","RegionName",20,20,360,110)
visual(trend,2,"lineChart",20,150,610,530,
       {"Category":[field("DimYear","Year")],"Y":[measure("Sale Price EUR"),measure("Median Household Income EUR")]})
visual(trend,3,"lineChart",650,150,610,530,
       {"Category":[field("DimYear","Year")],"Y":[measure("Price to Income"),measure("National Price to Income")]})
comparison = page("comparison","Regional comparison")
slicer(comparison,1,"DimYear","Year",20,20,300,110)
slicer(comparison,2,"DimRegion","RegionType",340,20,350,110)
visual(comparison,3,"barChart",20,150,610,530,
       {"Category":[field("DimRegion","RegionName")],"Y":[measure("Price to Income")]})
visual(comparison,4,"barChart",650,150,610,530,
       {"Category":[field("DimRegion","RegionName")],"Y":[measure("Permits per 1000 Households")]})
save(DEFINITION/"pages"/"pages.json",{"$schema":SCHEMA+"definition/pagesMetadata/1.1.0/schema.json",
     "pageOrder":[overview,trend,comparison],"activePageName":overview})
# Structural checks: every query projection points to a model property.
properties={t["name"]:{c["name"] for c in t["columns"]}|{m["name"] for m in t.get("measures",[])}
            for t in [fact,*dims]}
for file in DEFINITION.rglob("visual.json"):
    obj=json.loads(file.read_text())
    for role in obj["visual"]["query"]["queryState"].values():
        for projection in role["projections"]:
            source=next(iter(projection["field"].values()))
            assert source["Property"] in properties[source["Expression"]["SourceRef"]["Entity"]]
report_definition=json.loads((DEFINITION/"report.json").read_text())
for package in report_definition["resourcePackages"]:
    for item in package["items"]:
        assert (REPORT/"StaticResources"/package["type"]/item["path"]).is_file(), item["path"]
assert (REPORT/".platform").is_file() and (MODEL/".platform").is_file()
assert len(measures)==10
print("PBIP starter generated: 3 pages, 15 visuals, 10 measures; native Windows validation pending.")
