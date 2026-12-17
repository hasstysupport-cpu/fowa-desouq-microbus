"""After roads.py, add two service runs from OSM station and landmark nodes.
The stop coordinates are nearest road vertices, not surveyed boarding bays.
"""
import json,math
import networkx as nx
from pathlib import Path
from shapely.geometry import LineString
path=Path("assets/delta.json")
data=json.loads(path.read_text())
places=[
 [278.7,-1103.5,"محطة قطار فوه","rail"],
 [8705.2,7481.4,"محطة قطار دسوق","rail"],
 [8552.9,7560.5,"مزلقان المحطة","crossing"],
 [9338.1,7162.3,"مزلقان فوه","crossing"],
 [9055.9,7964.0,"نصب المصحف الشريف","historic"],
 [9026.2,8346.8,"حديقة حيوان دسوق","park"],
 [9050.9,8399.8,"ملاهي","park"]]
for p in places:
    if p not in data['labels']: data['labels'].append(p)
graph=nx.Graph()
for lines in data['tiles'].values():
    for x,z,u,v,w,_ in lines:
        graph.add_edge((x,z),(u,v),cost=math.hypot(x-u,z-v)*(1.15 if w<10 else 1))
graph=graph.subgraph(max(nx.connected_components(graph),key=len))
data["routes"]=data["routes"][:4]
for idx,points in [(2,[places[0],[206.7,-519.3,"وسط فوه"],[1357.8,-1091.8,"كفر العلوي"]]),(3,[places[1],places[4],places[5],[9601.3,8421.8,"محطة السرفيس"]])]:
    names,legs=data["routes"][idx]
    nodes=[tuple(legs[0][0])]
    for point in points:
        node=min(graph,key=lambda n:math.dist(n,point[:2]))
        print(point[2],round(math.dist(node,point[:2])))
        nodes.append(node)
    nodes.append(nodes[0])
    paths=[list(LineString(nx.shortest_path(graph,a,b,weight='cost')).simplify(.5).coords) for a,b in zip(nodes,nodes[1:])]
    data["routes"].append([[names[0],*[p[2] for p in points],names[0]],paths])
path.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')))
