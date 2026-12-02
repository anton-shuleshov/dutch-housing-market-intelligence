'use strict';
const data=window.HOUSING_DATA, $=id=>document.getElementById(id);
const regions=[...new Map(data.map(d=>[d.code,d.name]))].sort((a,b)=>a[1].localeCompare(b[1]));
for(const id of ['a','b']) for(const [code,name] of regions){const o=document.createElement('option');o.value=code;o.textContent=name;$(id).append(o);}
$('a').value='PV27';$('b').value='NL01';
const euro=new Intl.NumberFormat('en-IE',{style:'currency',currency:'EUR',maximumFractionDigits:0});
const num=new Intl.NumberFormat('en-GB',{maximumFractionDigits:2});
const fmt=(v,k)=>v==null?'—':k==='price'?euro.format(v):k==='income'?euro.format(v*1000):num.format(v)+(k==='ratio'?'×':'');
const series=code=>data.filter(r=>r.code===code).sort((a,b)=>a.year-b.year);
const NS='http://www.w3.org/2000/svg';
function svgEl(tag,attrs={},text){const e=document.createElementNS(NS,tag);for(const [k,v] of Object.entries(attrs))e.setAttribute(k,v);if(text!=null)e.textContent=text;return e;}
function redraw(){const a=series($('a').value),b=series($('b').value),k=$('metric').value;const all=[...a,...b].map(r=>r[k]).filter(Number.isFinite);const chart=$('chart');chart.replaceChildren();if(!all.length){chart.textContent='No observations available for this indicator.';$('legend').replaceChildren();$('rows').replaceChildren();$('head-a').textContent=a[0].name;$('head-b').textContent=b[0].name;comparisonNote(a,b,k);model();return;}const lo=0,hi=Math.max(...all)*1.1||1,W=860,H=310,L=105,R=25,T=15,B=45;const x=y=>L+(y-2015)/10*(W-L-R),y=v=>T+(hi-v)/(hi-lo)*(H-T-B);const s=svgEl('svg',{viewBox:`0 0 ${W} ${H}`,role:'img','aria-label':`Trend comparison: ${a[0].name} and ${b[0].name}`});for(let i=0;i<=4;i++){const v=hi*i/4,yy=y(v);s.append(svgEl('line',{x1:L,x2:W-R,y1:yy,y2:yy,stroke:'#d6e1e4'}),svgEl('text',{x:L-8,y:yy+4,'text-anchor':'end',fill:'#526773','font-size':12},fmt(v,k)));}for(let yr=2015;yr<=2025;yr+=2)s.append(svgEl('text',{x:x(yr),y:H-15,'text-anchor':'middle',fill:'#526773','font-size':12},yr));const colors=['#086f75','#a76b18'];[a,b].forEach((list,j)=>{let path='',last=null;for(const r of list){if(r[k]==null){last=null;continue;}path+=(last===r.year-1?' L':' M')+x(r.year)+' '+y(r[k]);last=r.year;}s.append(svgEl('path',{d:path,stroke:colors[j],'stroke-width':3,fill:'none','stroke-dasharray':j?'7 4':'none'}));for(const r of list){if(r[k]==null)continue;const c=svgEl('circle',{cx:x(r.year),cy:y(r[k]),r:3.5,fill:colors[j]});c.append(svgEl('title',{},`${list[0].name}, ${r.year}: ${fmt(r[k],k)}`));s.append(c);}});chart.append(s);$('legend').replaceChildren();[a,b].forEach((list,j)=>{const span=document.createElement('span'),dot=document.createElement('span');dot.className='dot';dot.style.background=colors[j];span.append(dot,document.createTextNode(list[0].name));$('legend').append(span);});$('head-a').textContent=a[0].name;$('head-b').textContent=b[0].name;$('rows').replaceChildren();for(let yr=2025;yr>=2015;yr--){const tr=document.createElement('tr');for(const v of [yr,fmt(a.find(r=>r.year===yr)?.[k],k),fmt(b.find(r=>r.year===yr)?.[k],k)]){const td=document.createElement('td');td.textContent=v;tr.append(td);}$('rows').append(tr);}comparisonNote(a,b,k);model();}
function model(){const row=data.find(r=>r.code===$('a').value&&r.year===2025);const rate=Number($('rate').value),deposit=Number($('deposit').value),term=Number($('term').value);$('rate-label').textContent=rate.toFixed(2);$('deposit-label').textContent=deposit;if(!row||row.price==null||!row.income||row.income<=0){for(const id of ['principal','payment','burden'])$(id).textContent='—';$('model-note').textContent='2025 inputs unavailable for this region.';return;}const p=row.price*(1-deposit/100),r=rate/1200,n=term*12,m=r===0?p/n:p*r/(1-Math.pow(1+r,-n));$('principal').textContent=euro.format(p);$('payment').textContent=euro.format(m);$('burden').textContent=num.format(100*m/(row.income*1000/12))+'%';$('model-note').textContent=`${row.name}: observed 2025 average transaction price ${euro.format(row.price)}; median disposable household income ${euro.format(row.income*1000)} per year. Scenario parameters are user-selected, not observed rates.`;}
function comparisonNote(a,b,k){
  const x=a.find(r=>r.year===2025)?.[k],y=b.find(r=>r.year===2025)?.[k];
  $('comparison-note').textContent=Number.isFinite(x)&&Number.isFinite(y)
    ? '2025 comparison: '+a[0].name+' '+fmt(x,k)+'; '+b[0].name+' '+fmt(y,k)+'.'
    : '2025 comparison: one or both regional values are unavailable. Historical observations remain available where reported.';
}
function downloadSelection(){
  const a=series($('a').value),b=series($('b').value),k=$('metric').value;
  const unit={ratio:'multiple',price:'EUR',income:'EUR',permits:'count',permit_rate:'per 1000 households'}[k];
  const csv=v=>'"'+String(v??'').replace(/"/g,'""')+'"';
  const lines=[['year','region_code','region_name','indicator','unit','value']];
  for(const list of [a,b]) for(const r of list){
    const value=r[k]==null?'':k==='income'?r[k]*1000:r[k];
    lines.push([r.year,r.code,r.name,k,unit,value]);
  }
  const blob=new Blob([lines.map(line=>line.map(csv).join(',')).join('\n')+'\n'],{type:'text/csv;charset=utf-8'});
  const url=URL.createObjectURL(blob),link=document.createElement('a');
  link.href=url;link.download='housing-comparison-'+a[0].code+'-'+b[0].code+'-'+k+'.csv';
  document.body.append(link);link.click();link.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
}
$('download-selection').addEventListener('click',downloadSelection);
for(const id of ['a','b','metric'])$(id).addEventListener('change',redraw);for(const id of ['rate','deposit','term'])$(id).addEventListener('input',model);redraw();
