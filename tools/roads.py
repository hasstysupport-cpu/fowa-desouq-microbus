"""Convert Overpass JSON to offline geometry. Requires networkx and shapely."""
import json, math, sys, networkx as nx
from shapely.geometry import LineString
from collections import defaultdict
def xy(p):
    return round((p['lon']-30.55)*95200,1), round((31.2-p['lat'])*111000,1)
def save(data):
    return json.dump(data,open('assets/delta.json','w'),ensure_ascii=False,separators=(',',':'))
graph=nx.Graph()
roads=[]
labels=[]
for e in json.load(open(sys.argv[1]))['elements']:
    t=e['tags']
    g=e.get('geometry',[e])
    if not g or 'lat' not in g[0]: continue
    pts=list(map(xy,g))
    x,z=pts[0]
    if not -2400<x<13300 or not -3300<z<10900: continue
    kind=t.get('highway')
    name=t.get('name:ar',t.get('name',''))
    if not kind:
        if name and t.get('place')!='administrative':
            labels.append([x,z,name,t.get('amenity','')])
        continue
    if kind not in 'residential living_street service unclassified trunk trunk_link primary secondary tertiary primary_link secondary_link tertiary_link motorway motorway_link'.split():continue
    wide=kind not in ('residential','living_street','service','unclassified')
    for a,b in zip(pts,pts[1:]):
        if a!=b: graph.add_edge(a,b,cost=math.dist(a,b)*(1 if wide else 1.7),name=name)
    roads.append([13 if wide else 8,name,pts])
graph=graph.subgraph(max(nx.connected_components(graph),key=len))
def stop(name,lat,lon):
    pos=xy(dict(lat=lat,lon=lon))
    return [name,min(graph,key=lambda n:math.dist(n,pos))]
f=stop('شارع الموقف الجديد • فوه',31.20767,30.54504)
d=stop('موقف دسوق أرياف',31.14279,30.65545)
lines=[[f,d],[d,f],[f,stop('وسط فوه',31.20468,30.55217),stop('كفر العلوي',31.20984,30.56426),stop('محطة فوه',31.20895,30.53809),f],[d,stop('وحدة المرور',31.13876,30.65126),stop('مسجد إبراهيم الدسوقي',31.12793,30.64671),stop('محطة السرفيس',31.12413,30.65085),d]]
routes=[]
for line in lines:
    parts=[]
    for (name,a),(dest,b) in zip(line,line[1:]):
        path=nx.shortest_path(graph,a,b,'cost')
        length=LineString(path).length
        print(name,dest,round(length),a,b)
        if len(line)==2:
            for ratio in [.33,.66]:
                p=LineString(path).interpolate(ratio,normalized=True)
                print(sorted((round(math.dist((p.x,p.y),v[:2])),v[2]) for v in labels)[:3])
        parts.append(list(LineString(path).simplify(.6).coords))
    routes.append([[l[0] for l in line],parts])
tiles=defaultdict(list)
def tile(p):
    return tiles[f'{math.floor(p[0]/100)},{math.floor(p[1]/100)}']
for w,name,points in roads:
    if len(points)<2:continue
    line=list(LineString(points).simplify(.65).coords)
    for a,b in zip(line,line[1:]):
        n=math.ceil(math.dist(a,b)/55)
        for j in range(n):
            def at(k):return [round(i+(l-i)*k/n,1) for i,l in zip(a,b)]
            tile(at(j+.5)).append([*at(j),*at(j+1),w,name])
print(len(roads),len(labels),len(tiles))
from shapely import STRtree,Point,Polygon
import random
rng=random.Random(23)
surfaces=defaultdict(list)
def add(x,z,w,l,a,h):
    surfaces[f'{math.floor(x/100)},{math.floor(z/100)}'].append([round(v,2) for v in (x,z,w,l,a,h)])
segments=[s for tiledata in tiles.values() for s in tiledata]
paths=STRtree([LineString([s[:2],s[2:4]]) for s in segments])
def clear(x,z,r):
    p=Point(x,z)
    return all(paths.geometries[i].distance(p)>r+segments[i][4]/2 for i in paths.query(p,predicate='dwithin',distance=r+7))
occupied=set()
def free(x,z):
    u,v=round(x/10),round(z/10)
    if (u,v) in occupied:return False
    occupied.add((u,v))
    return True
for e in json.load(open(sys.argv[2]))['elements']:
    pts=list(map(xy,e['geometry']))
    tags=e['tags']
    if len(pts)<2:continue
    if 'building' in tags and len(pts)>3:
        rect=Polygon(pts).minimum_rotated_rectangle
        if rect.geom_type!='Polygon':continue
        x,z=rect.centroid.coords[0]
        a,b,c=rect.exterior.coords[:3]
        w,l=math.dist(a,b),math.dist(b,c)
        if 3<min(w,l) and max(w,l)<90 and clear(x,z,math.hypot(w,l)/2):
            add(x,z,w,l,math.atan2(a[1]-b[1],b[0]-a[0]),rng.choice([6,9,12,15]))
            free(x,z)
    if tags.get('waterway') in ('river','canal','drain'):
        width={'river':180,'canal':12,'drain':6}[tags['waterway']]
        for a,b in zip(pts,pts[1:]):
            if math.dist(a,b)<.1:continue
            v=LineString([a,b])
            for k in range(0,math.ceil(v.length),80):
                x,z=v.interpolate(min(k+40,(k+v.length)/2)).coords[0]
                add(x,z,width,min(80,v.length-k)+width*.15,math.atan2(b[0]-a[0],b[1]-a[1]),0)
    if 'historic' in tags and 'name' in tags:
        labels.append([*pts[0],tags['name'],'historic'])
for a,b,c,d,w,name in segments:
    length=math.hypot(c-a,d-b)
    angle=math.atan2(c-a,d-b)
    if length<3:continue
    for j in range(0,int(length),14):
        for side in [-1,1]:
            x=a+(c-a)*j/length+side*math.cos(angle)*(w/2+9)
            z=b+(d-b)*j/length-side*math.sin(angle)*(w/2+9)
            urban=math.hypot(x,z+600)<1750 or math.hypot(x-9500,z-8200)<2350
            if not urban and rng.random()<.79:continue
            if clear(x,z,7.4) and free(x,z):
                add(x,z,10,10,angle+math.pi/2,rng.choice([6,9,12,15,18] if urban else [3,6,9]))
for x in range(-1800,12800,70):
    for z in range(-2200,10100,70):
        if math.hypot(x,z+600)>1800 and math.hypot(x-9500,z-8200)>2400 and clear(x,z,30):
            add(x,z,66,66,0,-1)
for i in [0,1]:
    path=routes[i][1][0]
    line=LineString(path)
    cuts=[min(range(len(path)),key=lambda j:math.dist(path[j],line.interpolate(t,normalized=True).coords[0])) for t in [.33,.66]]
    names=routes[i][0]
    mid=['طريق قبريط','طريق محلة مالك']
    routes[i]=[[names[0],*(mid if i==0 else mid[::-1]),names[1]],[path[:cuts[0]+1],path[cuts[0]:cuts[1]+1],path[cuts[1]:]]]
save(dict(routes=routes,tiles=tiles,labels=labels,surfaces=surfaces,source='© OpenStreetMap contributors, ODbL 1.0 https://www.openstreetmap.org/copyright'))
