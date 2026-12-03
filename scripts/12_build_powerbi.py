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
           "Rate Sensitivity PP":"0.0","Price Change vs 2015 %":"0.0%",
           "Rental Permits":"#,0","Owner Permits":"#,0","Household Count":"#,0",
           "Rental Share %":"0.0%","Mortgage Burden at 5%":"0.0%","Income Change vs 2015 %":"0.0%"}
for block in blocks:
    lines = [line for line in block.splitlines() if not line.startswith("//")]
    if not lines:
        continue
    name, expr = "\n".join(lines).split("=", 1)
    name = name.strip()
    measures.append({"name":name,"expression":expr.strip(),
                     "formatString":formats.get(name,"0.0"),"lineageTag":uid(name)})
# Report-specific defaults: apply only when the corresponding dimension is unfiltered.
# Preserve original measures and never aggregate incompatible geographic totals.
strict_measures=list(measures)
for m in strict_measures:
    n=m["name"]
    base="["+n+"]"
    expression=(
        "VAR HasRegion = ISFILTERED(DimRegion)\n"
        "VAR HasYear = ISFILTERED(DimYear)\n"
        "RETURN SWITCH(TRUE(), "
        "NOT HasRegion && NOT HasYear, CALCULATE("+base+", DimRegion[RegionCode] = \"PV27\", DimYear[Year] = 2025), "
        "NOT HasRegion, CALCULATE("+base+", DimRegion[RegionCode] = \"PV27\"), "
        "NOT HasYear, CALCULATE("+base+", DimYear[Year] = 2025), "+base+")")
    name="Report "+n
    measures.append({"name":name,"expression":expression,"formatString":m["formatString"],"lineageTag":uid(name)})
# Map measures return a value only for municipality keys in the map.
for n in ["Price to Income","Sale Price EUR","Permits per 1000 Households","Mortgage Burden %","Annual Permits"]:
    name="Map "+n
    measures.append({"name":name,
        "expression":'IF(SELECTEDVALUE(DimRegion[RegionType]) = "Municipality", [Report '+n+'])',
        "formatString":formats.get(n,"0.0"),"lineageTag":uid(name)})
# Tabular model names are case-insensitive. Fail before publishing an invalid PBIP.
column_names = {c["name"].casefold() for t in [fact, *dims] for c in t["columns"]}
measure_names = [m["name"].casefold() for m in measures]
assert len(measure_names) == len(set(measure_names)), "Duplicate measure names"
collisions = set(measure_names) & column_names
assert not collisions, f"Measure/column name collisions: {sorted(collisions)}"
print(f"Model naming validated: {len(measures)} unique measures; no column collisions.")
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
    return field("FactHousing",name if name.startswith("Map ") else "Report "+name,"Measure")
# Presentation layout follows the PBIR conventions from a Desktop-saved report.
def literal(value):
    return {"expr":{"Literal":{"Value":value}}}
def color(value):
    return {"solid":{"color":literal("'"+value+"'")}}
def background(value):
    return [{"properties":{"show":literal("true"),"color":color(value),
                           "transparency":literal("0D")}}]
def container(title):
    return {"title":[{"properties":{"show":literal("true"),
                    "text":literal("'"+title.replace("'","''")+"'"),
                    "alignment":literal("'left'"),"fontColor":color("#183A4C"),
                    "fontSize":literal("13D")}}],
            "background":background("#FFFFFF"),
            "border":[{"properties":{"show":literal("true"),"color":color("#CCDCE0"),
                                      "radius":literal("8D")}}]}
def visual(page, number, kind, x,y,w,h, roles, title):
    name = uid(page+str(number)).replace("-","")[:20]
    obj = {"$schema":SCHEMA+"definition/visualContainer/2.9.0/schema.json",
           "name":name,"position":{"x":x,"y":y,"width":w,"height":h,"z":number*1000,
                                    "tabOrder":number*1000},
           "visual":{"visualType":kind,"query":{"queryState":{
               role:{"projections":fields} for role,fields in roles.items()}},
               "drillFilterOtherVisuals":True,
               "visualContainerObjects":container(title)}}
    if kind=="slicer":
        obj["visual"]["objects"]={"data":[{"properties":{"mode":literal("'Dropdown'")}}]}
    save(DEFINITION/"pages"/page/"visuals"/name/"visual.json",obj)
def text_box(page, number, x,y,w,h, content, size, fg, bg, bold=False):
    name=uid(page+str(number)).replace("-","")[:20]
    style={"fontSize":str(size)+"pt","color":fg}
    if bold:
        style["fontWeight"]="bold"
    save(DEFINITION/"pages"/page/"visuals"/name/"visual.json",{
        "$schema":SCHEMA+"definition/visualContainer/2.9.0/schema.json",
        "name":name,"position":{"x":x,"y":y,"width":w,"height":h,"z":number*1000,"tabOrder":number*1000},
        "visual":{"visualType":"textbox","objects":{"general":[{"properties":{
            "paragraphs":[{"textRuns":[{"value":content,"textStyle":style}],
                           "horizontalTextAlignment":"left"}]}}]},
            "drillFilterOtherVisuals":True,"visualContainerObjects":{"background":background(bg)}}})
def page(name,label,headline,instructions):
    key = uid(name).replace("-","")[:20]
    save(DEFINITION/"pages"/key/"page.json", {
        "$schema":SCHEMA+"definition/page/2.1.0/schema.json","name":key,
        "displayName":label,"displayOption":"FitToPage","height":720,"width":1280,
        "objects":{"background":[{"properties":{"color":color("#EEF4F5"),
                                                  "transparency":literal("0D")}}]}})
    text_box(key,90,20,16,1240,56,headline,23,"#FFFFFF","#17394A",True)
    text_box(key,91,20,78,1240,40,instructions,12,"#315568","#E0ECEE")
    text_box(key,92,20,680,1240,28,"SOURCE: CBS | 2015–2025 verified baseline • Select filters to show valid geographic and annual values.",10,"#48616C","#EEF4F5")
    return key
def slicer(p,n,entity,prop,x,y,w,h,title):
    visual(p,n,"slicer",x,y,w,h,{"Values":[field(entity,prop)]},title)
overview = page("overview","Market overview","01  |  HOUSING MARKET INTELLIGENCE",
                "Default: Noord-Holland / 2025 • Select ONE region and ONE year to change the view.")
slicer(overview,1,"DimRegion","RegionName",20,130,610,100,"Region")
slicer(overview,2,"DimYear","Year",650,130,610,100,"Year")
labels=[("Sale Price EUR","Average sale price"),("Median Household Income EUR","Median annual household income"),
        ("Price to Income","Price / income ratio"),("Permits per 1000 Households","Permits per 1,000 households"),
        ("Mortgage Burden %","Illustrative mortgage burden"),("Rate Sensitivity PP","Rate sensitivity (percentage points)")]
for n,(name,title) in enumerate(labels,3):
    i=n-3
    visual(overview,n,"cardVisual",20+(i%3)*415,245+(i//3)*210,395,195,{"Data":[measure(name)]},title)
trend = page("trend","Historical trends","02  |  PRICE, INCOME & AFFORDABILITY",
             "Default: Noord-Holland • Select ONE region; national benchmark remains independent.")
slicer(trend,1,"DimRegion","RegionName",20,130,1240,94,"Region")
visual(trend,2,"lineChart",20,238,610,208,
       {"Category":[field("DimYear","Year")],"Y":[measure("Sale Price EUR")]},"Sale price over time (EUR)")
visual(trend,4,"lineChart",20,460,610,204,
       {"Category":[field("DimYear","Year")],"Y":[measure("Median Household Income EUR")]},"Household income over time (EUR)")
visual(trend,3,"lineChart",650,238,610,426,
       {"Category":[field("DimYear","Year")],"Y":[measure("Price to Income"),measure("National Price to Income")]},"Affordability ratio vs Netherlands")
comparison = page("comparison","Regional comparison","03  |  REGIONAL HOUSING COMPARISON",
                  "Default year: 2025 • Choose Municipality to exclude national and provincial aggregates.")
slicer(comparison,1,"DimYear","Year",20,130,610,100,"Year")
slicer(comparison,2,"DimRegion","RegionType",650,130,610,100,"Geographic level")
visual(comparison,3,"barChart",20,245,610,419,
       {"Category":[field("DimRegion","RegionName")],"Y":[measure("Price to Income")]},"Price / income by region")
visual(comparison,4,"barChart",650,245,610,419,
       {"Category":[field("DimRegion","RegionName")],"Y":[measure("Permits per 1000 Households")]},"Permits per 1,000 households by region")
# Native custom shape maps: use the same code-based municipal geography as the website.
# Unquantized TopoJSON supports polygon rings and multipolygons without a geocoding service.
geometry=json.loads((ROOT/"data/raw/external/gemeenten_2025.geojson").read_text(encoding="utf-8"))
with (ROOT/"powerbi/data/DimRegion.csv").open(encoding="utf-8") as f:
    municipal_codes={row["RegionCode"] for row in csv.DictReader(f) if row["RegionType"]=="Municipality"}
arcs=[]
geometries=[]
def ring_arc(ring, outer):
    ring=list(ring)
    assert len(ring)>=4 and ring[0]==ring[-1]
    area=sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(ring,ring[1:]))
    # D3 spherical geometry convention: clockwise exterior, counterclockwise holes.
    if (outer and area>0) or (not outer and area<0):
        ring.reverse()
    idx=len(arcs)
    arcs.append(ring)
    return [idx]
def polygon_arcs(poly):
    return [ring_arc(ring,i==0) for i,ring in enumerate(poly)]
for f in geometry["features"]:
    code=f["properties"]["statcode"]
    if code not in municipal_codes:
        continue
    g=f["geometry"]
    assert g["type"] in ("Polygon","MultiPolygon")
    a=polygon_arcs(g["coordinates"]) if g["type"]=="Polygon" else [polygon_arcs(p) for p in g["coordinates"]]
    geometries.append({"type":g["type"],"arcs":a,"id":code,"properties":{"name":code}})
assert len(geometries)==len(municipal_codes)==44
assert {g["id"] for g in geometries}==municipal_codes
map_file="noord_holland_municipalities_2025.json"
save(REPORT/"StaticResources"/"RegisteredResources"/map_file,
     {"type":"Topology","objects":{"municipalities":{"type":"GeometryCollection","geometries":geometries}},"arcs":arcs})
report_path=DEFINITION/"report.json"
report_meta=json.loads(report_path.read_text(encoding="utf-8"))
report_meta["resourcePackages"].append({"name":"RegisteredResources","type":"RegisteredResources",
    "items":[{"name":map_file,"path":map_file,"type":"ShapeMap"}]})
save(report_path,report_meta)
def shape_map(p,n,x,y,w,h,metric,title):
    visual(p,n,"shapeMap",x,y,w,h,
           {"Category":[field("DimRegion","RegionCode")],
            "Value":[measure("Map "+metric)],
            "Tooltips":[field("DimRegion","RegionName"),measure("Map Sale Price EUR"),measure("Map Price to Income"),measure("Map Permits per 1000 Households")]},title)
    path=DEFINITION/"pages"/p/"visuals"/uid(p+str(n)).replace("-","")[:20]/"visual.json"
    o=json.loads(path.read_text(encoding="utf-8"))
    o["visual"]["objects"]={
      "shape":[{"properties":{"datasourceType":literal("'file_upload'"),"mapUrl":literal("''"),
          "map":{"geoJson":{"type":literal("'packaged'"),"name":literal("'"+map_file+"'"),
                "content":{"expr":{"ResourcePackageItem":{"PackageName":"RegisteredResources","PackageType":1,"ItemName":map_file}}}}}}}],
      "dataPoint":[{"properties":{"fillRule":{"linearGradient2":{
          "min":{"color":literal("'minColor'")},"max":{"color":literal("'maxColor'")}}}}}]}
    save(path,o)
geo=page("geography","Municipal maps","04  |  SPATIAL HOUSING INTELLIGENCE",
         "44 municipal boundaries (2025) • Default year 2025 • Click a municipality or hover for details.")
slicer(geo,1,"DimYear","Year",20,130,360,90,"Year")
text_box(geo,93,400,130,860,90,"Maps join by CBS region code. Historical observations use fixed 2025 boundaries; uncolored areas have no displayed metric.",12,"#315568","#E0ECEE")
shape_map(geo,2,20,235,610,429,"Price to Income","Housing affordability | price / annual income")
shape_map(geo,3,650,235,610,429,"Permits per 1000 Households","Construction intensity | permits per 1,000 households")
supply=page("supply","Construction & supply","05  |  HOUSING SUPPLY & CONSTRUCTION",
            "Default: Noord-Holland • Cards show 2025. Permits are approvals, not completed homes.")
slicer(supply,1,"DimRegion","RegionName",20,130,610,90,"Region")
text_box(supply,93,650,130,610,90,"Cards show 2025; charts preserve all eleven years.",12,"#315568","#E0ECEE")
for n,(m,t) in enumerate([("Annual Permits","Annual residential permits"),("Rental Permits","Rental permits"),("Owner Permits","Owner-occupied permits"),("Rental Share %","Rental share of permits")],3):
    visual(supply,n,"cardVisual",20+(n-3)*310,235,295,150,{"Data":[measure(m)]},t)
visual(supply,7,"clusteredColumnChart",20,400,610,264,
       {"Category":[field("DimYear","Year")],"Y":[measure("Rental Permits"),measure("Owner Permits")]},"Rental and owner-occupied permits")
visual(supply,8,"lineChart",650,400,610,264,
       {"Category":[field("DimYear","Year")],"Y":[measure("Permits per 1000 Households")]},"Construction intensity by year")
mortgage=page("mortgage","Mortgage sensitivity","06  |  FINANCING & RATE SENSITIVITY",
              "Illustrative financing scenario: 3.41% vs 5% • Not mortgage eligibility or personal financial advice.")
slicer(mortgage,1,"DimRegion","RegionName",20,130,1240,90,"Region")
for n,(m,t) in enumerate([("Mortgage Burden %","Latest modeled burden"),("Mortgage Burden at 5%","Latest burden at 5%"),("Rate Sensitivity PP","Rate sensitivity (percentage points)")],2):
    visual(mortgage,n,"cardVisual",20+(n-2)*415,235,395,150,{"Data":[measure(m)]},t)
visual(mortgage,5,"lineChart",20,400,610,264,
       {"Category":[field("DimYear","Year")],"Y":[measure("Mortgage Burden %")]},"Modeled mortgage burden (baseline)")
visual(mortgage,6,"lineChart",650,400,610,264,
       {"Category":[field("DimYear","Year")],"Y":[measure("Rate Sensitivity PP")]},"Modeled rate sensitivity (percentage points)")
growth=page("growth","Growth & benchmarks","07  |  LONG-TERM GROWTH & BENCHMARKS",
            "Compare change since 2015; default region Noord-Holland and latest observation in cards.")
slicer(growth,1,"DimRegion","RegionName",20,130,1240,90,"Region")
for n,(m,t) in enumerate([("Price Change vs 2015 %","Sale-price change since 2015"),("Income Change vs 2015 %","Income change since 2015"),("Affordability Gap vs NL","Price / income gap vs Netherlands")],2):
    visual(growth,n,"cardVisual",20+(n-2)*415,235,395,150,{"Data":[measure(m)]},t)
visual(growth,5,"lineChart",20,400,610,264,
       {"Category":[field("DimYear","Year")],"Y":[measure("Price Change vs 2015 %"),measure("Income Change vs 2015 %")]},"Price and income change since 2015")
visual(growth,6,"lineChart",650,400,610,264,
       {"Category":[field("DimYear","Year")],"Y":[measure("Affordability Gap vs NL")]},"Affordability gap versus national benchmark")
save(DEFINITION/"pages"/"pages.json",{"$schema":SCHEMA+"definition/pagesMetadata/1.1.0/schema.json",
     "pageOrder":[overview,trend,comparison,geo,supply,mortgage,growth],"activePageName":overview})
# Structural checks: every query projection points to a model property.
properties={t["name"]:{c["name"] for c in t["columns"]}|{m["name"] for m in t.get("measures",[])}
            for t in [fact,*dims]}
for file in DEFINITION.rglob("visual.json"):
    obj=json.loads(file.read_text())
    for role in obj["visual"].get("query",{}).get("queryState",{}).values():
        for projection in role["projections"]:
            source=next(iter(projection["field"].values()))
            assert source["Property"] in properties[source["Expression"]["SourceRef"]["Entity"]]
report_definition=json.loads((DEFINITION/"report.json").read_text())
for package in report_definition["resourcePackages"]:
    for item in package["items"]:
        assert (REPORT/"StaticResources"/package["type"]/item["path"]).is_file(), item["path"]
assert (REPORT/".platform").is_file() and (MODEL/".platform").is_file()
assert len(strict_measures)==16 and len(measures)==37
assert len(list((DEFINITION/"pages").glob("*/page.json")))==7
assert len([p for p in DEFINITION.rglob("visual.json") if json.loads(p.read_text())["visual"]["visualType"]=="shapeMap"])==2
print(f"PBIP generated: 7 pages, {len(list(DEFINITION.rglob('visual.json')))} visual containers, 37 measures, 2 shape maps / 44 municipalities; Desktop validation pending.")
