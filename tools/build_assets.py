"""Blender 5.3+   blender -b --factory-startup --python tools/build_assets.py
Pass one or more output stems after -- to rebuild a subset.
Design coordinates are Godot metres, right-handed Y up, heroes face +Z.
"""
import bpy
import math
import random
import sys
from mathutils import Vector as V
from math import sin, cos, pi, tau
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "models"
OUT.mkdir(exist_ok=True, parents=True)
ONLY = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
rng = random.Random()
parts = {}
catalog = {}

# Swatches are in sRGB, vertex attributes in linear light.
iron, plate, steel, edge, black = "39394a", "626276", "878999", "c9c8bd", "171621"
coal, soot, fold, seam = "242430", "333341", "444452", "67606a"
hide, leather, tan = "41282a", "6b4536", "9a7050"
wine, garnet, scarlet, blood = "491627", "812033", "ae2933", "ce4540"
bronze, brass, gold, pale = "654432", "a07246", "d19b57", "f2d794"
wood, bark, rust = "835139", "4a322b", "884630"
bone, ivory, shade = "c2ab86", "eadaba", "93775a"
stone, stone2, ash, trim, darkstone = "656375", "787789", "545365", "92909a", "393a4c"
fire, core, ice = "ff6708", "ffdf71", "95e9ff"


def model(name):
    def register(fun):
        catalog[name] = fun
        return fun
    return register


def to_blender(p):
    return (p[0], -p[2], p[1])


def linear(c):
    return tuple(((int(c[i:i+2], 16) / 255 + 0.055) / 1.055) ** 2.4 for i in (0, 2, 4))


class Part:
    """Unwelded corners retain hard normals, local paint and sharp creases."""
    def __init__(self, name, pivot=(0,0,0), parent=None):
        self.name, self.origin, self.parent = name, V(pivot), parent
        assert name not in parts, name
        self.verts, self.faces, self.colors = [], [], []
        parts[name] = self

    def face(self, vs, color, variation=0.10):
        pts = [V(p) for p in vs]
        if len(pts) > 3:
            for i in range(1, len(pts) - 1):
                self.face((pts[0], pts[i], pts[i+1]), color, variation)
            return
        if (pts[1]-pts[0]).cross(pts[2]-pts[0]).length < 0.0000001:
            return
        base = len(self.verts)
        factor = 1 + rng.uniform(-variation, variation)
        srgb = rng.choice(color) if isinstance(color, (tuple, list)) else color
        rgb = tuple(min(x*factor, 1) for x in linear(srgb))
        self.colors.extend([rgb+(1,)]*3)
        self.faces.append((base,base+1,base+2))
        self.verts.extend(to_blender(p-self.origin) for p in pts)

    def strip(self, low, high, color, closed=False):
        for i in range(len(low) if closed else len(low)-1):
            j = (i+1) % len(low)
            self.face([low[i],low[j],high[j],high[i]], color)

    def loft(self, rings, colors, n=8, phase=0, caps='bt', warp=None):
        # ring = height, rx, rz, centre-x, centre-z
        prev = None
        for j, r in enumerate(rings):
            y, xrad, zrad, x, z = list(r)+[0]*(5-len(r))
            ring = []
            for i in range(n):
                a = i*tau/n + phase
                p = V((x+sin(a)*xrad, y, z+cos(a)*zrad))
                ring.append(warp(p,i,j,a) if warp else p)
            if not j and 'b' in caps:
                self.face(ring[::-1], colors[0])
            if prev:
                self.strip(prev, ring, colors[min(j-1,len(colors)-1)], True)
            prev = ring
        if 't' in caps:
            self.face(ring, colors[-1])

    def bar(self, start, end, ra, rb=None, color=iron, n=5, caps=False, phase=0):
        a,b=V(start),V(end)
        axis=(b-a).normalized()
        u=V((1,0,0)) if abs(axis.x)<0.85 else V((0,0,1))
        u=(u-axis.dot(u)*axis).normalized()
        v=u.cross(axis)
        if rb is None:
            rb=ra
        def band(p,r):
            return [p+r*(sin(i*tau/n+phase)*u+cos(i*tau/n+phase)*v) for i in range(n)]
        lo,hi=band(a,ra),band(b,rb)
        self.strip(lo,hi,color,True)
        if caps:
            self.face(lo[::-1],color)
            self.face(hi,color)

    def rim(self, pts, r, col, n=4, loop=False):
        for a,b in zip(pts,pts[1:]+([pts[0]] if loop else [])):
            self.bar(a,b,r,r,col,n)

    def gem(self, p, radii, color, n=5):
        x,y,z=p
        w,h,d=radii
        self.loft([(y-h,0,0,x,z),(y,w,d,x,z),(y+h,0,0,x,z)],[color],n,caps='')

    def plate(self, outline, z, depth, col, border=None):
        points=[(x,y,z) for x,y in outline]
        back=[(x,y,z-depth) for x,y in outline]
        self.face(points,col)
        self.face(back[::-1],col)
        self.strip(points,back,border or col,True)

    def bake(self):
        mesh=bpy.data.meshes.new(self.name+"_Geometry") if self.faces else None
        if mesh:
            mesh.from_pydata(self.verts, [], self.faces)
            mesh.update()
            attr=mesh.color_attributes.new(name="Patina",type='FLOAT_COLOR',domain='CORNER')
            attr.data.foreach_set("color", [x for rgba in self.colors for x in rgba])
            mesh.color_attributes.active_color_index=0
        self.obj=bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(self.obj)
        if self.parent:
            self.obj.parent=self.parent.obj
        self.obj.location=to_blender(self.origin-(self.parent.origin if self.parent else V((0,0,0))))


def export(name, fun):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear()
    rng.seed(name)
    fun()
    for p in parts.values():
        p.bake()
    count=sum(len(p.faces) for p in parts.values())
    print("ASH MODEL",name,count,"triangles",[(k,len(p.faces)) for k,p in parts.items()])
    bpy.ops.export_scene.gltf(
        filepath=str(OUT/(name+".glb")), export_format='GLB',
        export_yup=True, export_texcoords=False, export_normals=True,
        export_materials='NONE', export_vertex_color='ACTIVE',
        export_active_vertex_color_when_no_material=True,
        export_animations=False, export_skins=False, export_cameras=False,
        export_lights=False, export_extras=False)


def hood(p, scale=1, y=0, skeletal=False):
    # Fitted fabric rings recede from the dark opening to a swept peak.
    def loop(cx,cy,cz,rx,ry,tip):
        pts=[]
        for i in range(10):
            a=i*tau/10
            x=sin(a)*rx
            pts.append(((x+cx)*scale,y+(cy+cos(a)*ry)*scale,
                        (cz+tip*cos(a)+(0.029*cos(3*a) if rx>0 else 0))*scale))
        return pts
    contours=[
        loop(0,1.911,.133,.131,.177,.04),
        loop(0,1.926,.233,.159,.214,.051),
        loop(0,1.935,.196,.204,.235,.045),
        loop(0,1.973,-.010,.219,.275,.02),
        loop(-.013,1.956,-.190,.160,.204,-.005),
        loop(-.037,2.027,-.268,0,0,0)]
    for k,col in enumerate([coal,fold,(coal,soot),soot,(coal,soot)]):
        p.strip(contours[k],contours[k+1],col,True)
    p.face(contours[0][::-1],black)
    if not skeletal:
        p.gem((0,y+1.905*scale,.152*scale),(.104*scale,.14*scale,.084*scale),"14131d",6)
        for s in (-1,1):
            p.face([(0,y+1.78*scale,.24*scale),(s*.108*scale,y+1.97*scale,.206*scale),
                    (0,y+2.071*scale,.20*scale)],"12111c")
    if skeletal:
        skull(p,y,scale)


def skull(p,off=0,scale=1):
    rings=[(1.781,.076,.055,0,.225),(1.839,.091,.062,0,.22),(1.886,.127,.085,0,.219),
           (1.977,.135,.091,0,.185),(2.033,.112,.081,0,.172),(2.069,.05,.042,0,.17)]
    p.loft([(off+a*scale,b*scale,c*scale,d,e*scale) for a,b,c,d,e in rings],
           [shade,bone,ivory,bone,ivory],7)
    def pt(x,h,z):
        return (x*scale,off+h*scale,z*scale)
    for s in (-1,1):
        p.face([pt(s*x,h,z) for x,h,z in [(.016,1.961,.319),(.091,1.962,.29),
            (.112,1.916,.297),(.081,1.879,.321),(.031,1.893,.327)]],black)
        p.face([pt(.04*s,1.937,.336),pt(.073*s,1.932,.328),pt(.052*s,1.919,.338)],fire)
    p.face([pt(0,1.9,.335),pt(-.025,1.851,.333),pt(.025,1.855,.329)],black)
    p.face([pt(-.077,1.813,.312),pt(.077,1.813,.312),pt(.094,1.845,.311),pt(-.094,1.845,.311)],black)
    for i in range(-3,4):
        x=i*.021
        p.face([pt(x-.007,1.817,.32),pt(x+.008,1.817,.32),
                pt(x+.006,1.85,.327),pt(x-.007,1.852,.326)],ivory)


def tattered(p,y0=1.73,length=1.23,width=.47,colors=(wine,garnet,scarlet),back=-.22,n=11):
    last=[]
    for j in range(4):
        line=[]
        for i in range(n):
            t=2*i/(n-1)-1
            k=(0,.32,.70,1)[j]
            fray=(.211*(i%2)+rng.uniform(-.129,.105)+.116*abs(t)) if j==3 else 0
            line.append((t*width*(.647+k*.39)-.043*k+.052*sin(3.21*i+j*1.242)*k, y0-length*k+fray-.06*t*t,
                         back-.067*((i+j)%2)*k-.341*k*k+.109*t*t+.037*sin(i*1.437+j*1.28)))
        if last:
            p.strip(last,line,colors)
        last=line


def lamp(parent,pos,sz=1.0,tag="Lantern"):
    x,y,z=pos
    p=Part(tag,pos,parent)
    def r(h,w):
        return (y+h*sz,sz*w,sz*w,x,z)
    p.loft([r(-.41,.049),r(-.384,.121),r(-.35,.13),r(-.329,.103),
            r(-.156,.105),r(-.134,.128),r(-.108,.098),r(-.054,.036)],
            [bronze,brass,iron,core,iron,brass,bronze],6)
    for i in range(6):
        a=tau*i/6
        u=x+sin(a)*sz*.105
        v=z+cos(a)*sz*.105
        p.bar((u,y-.362*sz,v),(u,y-.125*sz,v),sz*.015,sz*.015,bronze,3)
    p.bar(pos,(x,y-.085*sz,z),.021*sz,.027*sz,brass,5)
    return p


@model("penitent")
def penitent():
    torso=Part("Spine",(0,.995,0))
    head=Part("Hood",(0,1.743,0),torso)
    hood(head)
    # Cuirass over articulated floating ribs of blackened steel.
    def chevron(v,i,j,a):
        v.y-=max(0,cos(a))**4*(.099 if j in (3,4,5,6,7) else .032)
        return v
    torso.loft([(.87,.242,.192),(1.04,.268,.207),(1.18,.24,.174),(1.247,.296,.212),
                (1.267,.287,.203),(1.414,.338,.23),(1.442,.348,.235),(1.562,.386,.231),
                (1.677,.282,.171),(1.714,.179,.14)],
                [soot,iron,plate,steel,iron,steel,plate,steel,iron],8,caps='',warp=chevron)
    torso.loft([(1.55,.27,.237),(1.626,.389,.247),(1.697,.315,.23),(1.725,.24,.19),
                (1.772,.281,.219),(1.832,.229,.196)],[coal,fold,soot,coal,fold],8,caps='',warp=chevron)
    torso.loft([(1.045,.30,.219),(1.142,.291,.215),(1.156,.29,.217)],[leather,tan],8,caps='')
    torso.plate([(-.069,1.041),(.058,1.041),(.062,1.142),(-.074,1.142)],.23,.042,brass)
    torso.face([(-.049,1.055,.233),(.038,1.055,.233),(.041,1.129,.233),(-.046,1.129,.233)],hide)
    # Diagonal leather baldric, closely fitted to the plate contours.
    belt=[(-.27,1.238,.139),(-.14,1.284,.217),(.04,1.404,.258),(.2,1.52,.213),(.31,1.599,.131)]
    torso.strip([(x,y-.039,z) for x,y,z in belt],[(x,y+.043,z+.004) for x,y,z in belt],leather)
    torso.rim([(x,y-.039,z) for x,y,z in belt],.009,tan,3)
    torso.gem((.073,1.428,.259),(.071,.067,.021),brass,4)
    # Folded, forked waist cloth.
    a=[];b=[];c=[]
    for i in range(7):
        x=(i-3)*.049
        a.append((x,1.043,.21-.022*abs(i-3)))
        b.append((x*1.12,.87,.258+.042*(i%2)))
        c.append((x*1.19,.62+.047*abs(i-3)+.078*(i%2),.29+.037*(i%2)))
    torso.strip(b,a,(garnet,wine,scarlet));torso.strip(c,b,(scarlet,garnet))
    cape=Part("Cape",(0,1.651,-.202),torso)
    tattered(cape,length=1.333,colors=("621e2b","842537","972532"))
    lamp(torso,(.412,1.11,-.172),1.043)
    for s,label in ((-1,"R"),(1,"L")):
        arm=Part("Arm"+label,(s*.355,1.568,0),torso)
        arm.loft([(1.224,.081,.093,s*.463,.012),(1.309,.126,.127,s*.454),
                  (1.424,.112,.124,s*.41),(1.568,.131,.128,s*.364)],
                 [iron,soot,black],6,caps='')
        # Layered, pointed pauldrons.
        def shoulder(v,i,j,a):
            v.y+=s*(s*.4-v.x)*(.49 if j<4 else .23)
            return v
        arm.loft([(1.391,.143,.167,s*.404),(1.406,.161,.19,s*.408),(1.501,.14,.17,s*.392),
                  (1.5,.214,.232,s*.4),(1.523,.218,.237,s*.4),(1.676,.144,.18,s*.34),
                  (1.733,.066,.087,s*.318)], [steel,iron,coal,edge,plate,steel],6,caps='t',warp=shoulder)
        arm.gem((s*.484,1.522,.189),(.031,.031,.021),steel,4)
        arm.gem((s*.553,1.482,0),(.025,.026,.021),brass,4)
        fore=Part("Fore"+label,(s*.462,1.263,.019),arm)
        fore.loft([(.885,.07,.079,s*.473,.161),(.965,.096,.11,s*.474,.137),
                   (1.017,.069,.08,s*.474,.117),(1.047,.105,.105,s*.47,.107),
                   (1.208,.119,.12,s*.464,.056),(1.246,.109,.12,s*.463,.047),
                   (1.283,.073,.085,s*.462,.026)],[plate,coal,steel,plate,leather,iron],6)
        Part("Hand"+label,(s*.474,.941,.173),fore)
        leg=Part("Leg"+label,(s*.155,.922,0))
        leg.loft([(.5,.101,.097,s*.196,.035),(.77,.142,.143,s*.18),
                 (.883,.14,.138,s*.169),(.978,.146,.146,s*.157)], [soot,hide,coal],6,caps='')
        shin=Part("Shin"+label,(s*.2,.523,.035),leg)
        shin.loft([(.016,.138,.234,s*.223,.056),(.08,.137,.224,s*.221,.059),
                   (.153,.101,.141,s*.218,.005),(.222,.083,.106,s*.216,-.016),
                   (.408,.108,.127,s*.213,-.01),(.466,.117,.108,s*.205,.01),
                   (.556,.122,.129,s*.197,.032)], [black,plate,iron,plate,leather,iron],6,caps='b')
        shin.gem((s*.2,.518,.128),(.128,.142,.097),steel,5)
        # Lapped hip tassets, skewed over the legs.
        for j in range(2):
            y=.798+.117*j
            x=s*(.245-.026*j)
            low=[(x-s*.092,y+.042,.155),(x+s*.109,y,.14),(x+s*.131,y,-.089),(x,y+.03,-.153)]
            up=[(u-s*.041,h+.135,w*.96) for u,h,w in low]
            torso.strip(low,up,plate if j else iron)
            torso.strip(low,[(u,h+.018,w+.001) for u,h,w in low],steel)

def blade(p, stations, widths, cols, depth=.052):
    # The ridges and recessed fuller remain separate facets all the way to the point.
    for side in (-1,1):
        prev=[]
        for x,y,w in stations:
            row=[(x+w*t,y,d*side*depth*min(1,w/.05)) for t,d in widths]
            if prev:
                for i,c in enumerate(cols):
                    p.face([prev[i],prev[i+1],row[i+1],row[i]][::side],c)
            prev=row


def grip(p, thick=.039, length=.33):
    p.bar((0,-length,0),(0,.208,0),thick,thick,hide,7,True)
    for i in range(6):
        y=-length+.041+(length+.121)*i/6
        p.bar((0,y,0),(0,y+.036,0),thick*1.05,thick*1.12,leather,6)
    p.bar((0,-length-.025,0),(0,-length+.011,0),thick*1.43,thick*1.3,steel,6)
    p.gem((0,-length-.077,0),(.081,.084,.071),plate,5)


@model("vigil")
def vigil():
    p=Part("VigilBlade")
    grip(p)
    p.gem((0,.194,0),(.098,.092,.099),steel,6)
    for s in (-1,1):
        p.bar((0,.178,0),(s*.274,.233,0),.067,.033,plate,5,True)
        p.gem((s*.274,.233,0),(.041,.054,.049),steel,5)
    blade(p,[(0,.193,.118),(0,.54,.127),(0,.608,.153),(0,.656,.114),
             (0,1.172,.108),(0,1.696,.088),(0,1.961,0)],
          [(-1,0),(-.73,.79),(-.23,1),(-.13,.57),(.13,.57),(.23,1),(.73,.79),(1,0)],
          [edge,steel,plate,iron,plate,steel,edge])


@model("halberd")
def halberd():
    p=Part("BeardedAxe")
    p.loft([(-1.078,.053,.053),(-1.01,.045,.045),(-.23,.039,.039,.022),
            (.04,.042,.042),(.794,.037,.037,-.022),(1.11,.047,.047,-.043),
            (1.171,.07,.07,-.043),(1.472,0,0,-.043)], [iron,wood,bark,wood,wood,plate,(steel,rust)],7)
    for y in (.755,.937,1.091):
        x=-.021-.064*(y-.75)
        p.bar((x,y,0),(x,y+.061,0),.063,.069,iron,7,True)
    # Hooked back spike and a crescent edge split at two rusted chips.
    p.plate([(.0,.906),(.203,.953),(.277,.901),(.196,1.014),(-.019,1.033)],.029,.058,plate,rust)
    for s in (-1,1):
        a=[(-.051,.862,.038*s),(-.153,.803,.049*s),(-.161,.998,.044*s),(-.051,1.03,.036*s)]
        p.face(a,(rust,bronze))
        outer=[(-.243,.383),(-.292,.636),(-.322,.747),(-.291,.771),(-.339,.79),
               (-.361,.947),(-.337,.973),(-.372,.989),(-.33,1.198)]
        ridge=[(x+.068,(y-.82)*.83+.82,s*.037) for x,y in outer]
        p.strip([(x,y,0) for x,y in outer],ridge,(steel,shade,plate))
        p.strip(ridge,[(-.116,min(max(y,.758),1.032),s*.024) for x,y in outer],(rust,bronze,leather,iron))
    for y in (.873,.987):
        for s in (-1,1):
            p.gem((-.105,y,.043*s),(.022,.022,.017),brass,5)
    for i in range(4):
        y=.022+i*.061
        p.bar((0,y,0),(-.001,y+.052,0),.047,.042,hide,6)


@model("verger")
def verger():
    spine=Part("Spine",(0,.915,0))
    # Robe with asymmetrical holes in the hem.
    def rags(v,i,j,a):
        if j==0:
            v.y+=.305*(i%2)+rng.uniform(-.11,.08)
            v.x+=.059*sin(8.73*i)
        if j<2:
            v.z+=.042*(i%2)
        return v
    spine.loft([(.231,.474,.269,0,-.025),(.64,.373,.235),(.906,.252,.181),
                (1.079,.173,.15),(1.119,.18,.159)],[ (coal,soot,fold),soot,hide,tan],16,caps='',warp=rags)
    spine.loft([(1.09,.132,.111),(1.233,.147,.104),(1.508,.265,.142),
                (1.647,.24,.149),(1.79,.086,.086,0,.024)],[coal,black,coal,shade],7,caps='')
    spine.bar((0,1.173,.113),(0,1.584,.178),.042,.061,bone,5)
    # The crescent ribs float clear of the charcoal undercloth.
    for j in range(4):
        for s in (-1,1):
            y=1.527-j*.073
            w=.248-j*.02
            spine.rim([(s*.027,y,.171),(s*w*.72,y-.072,.146),
                       (s*w,y-.061,.045),(s*w*.86,y-.034,-.041)],.022,ivory,4)
    spine.loft([(1.564,.296,.178),(1.661,.4,.197),(1.745,.251,.185),
                (1.779,.277,.201),(1.847,.187,.144)],
               [coal,fold,soot,coal],8,caps='',warp=lambda v,i,j,a: v-V((0,.09*max(0,cos(a))**5,0)))
    tattered(spine,1.67,.807,.42,(coal,soot,fold),-.136)
    head=Part("Hood",(0,1.73,.032),spine)
    hood(head,skeletal=True)
    for s,label in ((-1,"R"),(1,"L")):
        arm=Part("Arm"+label,(s*.329,1.589,0),spine)
        arm.bar((s*.324,1.558,0),(s*.466,1.202,.016),.062,.045,bone,5)
        arm.loft([(1.122,.117,.122,s*.452),(1.37,.105,.118,s*.406),
                  (1.524,.134,.162,s*.358),(1.652,.115,.112,s*.273)],
                 [(coal,soot),soot,fold],8,caps='t',warp=lambda v,i,j,a:v+V((0,.16*(i%2) if j==0 else 0,0)))
        fore=Part("Fore"+label,(s*.466,1.242,.015),arm)
        for t in (-1,1):
            fore.bar((s*.468,1.249,.014+.019*t),(s*.494,.939,.193+.023*t),.033,.024,bone,5)
        fore.gem((s*.466,1.239,.013),(.066,.081,.065),shade)
        fore.gem((s*.491,.919,.209),(.068,.105,.069),bone)
        for j in range(4):
            z=.165+j*.032
            fore.rim([(s*.518,.921,z),(s*.535,.826,z+.037),(s*.497,.75+.016*j,z+.046)],.014,ivory,3)
        Part("Hand"+label,(s*.509,.88,.205),fore)
        leg=Part("Leg"+label,(s*.14,.911,0))
        leg.bar((s*.116,.865,0),(s*.188,.516,.121),.072,.065,bone,6)
        shin=Part("Shin"+label,(s*.188,.516,.121),leg)
        shin.gem((s*.188,.516,.121),(.084,.092,.089),shade)
        shin.bar((s*.188,.516,.121),(s*.243,.086,0),.058,.044,bone,5)
        shin.bar((s*.151,.476,.093),(s*.207,.102,-.01),.021,.022,ivory,4)
        shin.gem((s*.243,.072,.041),(.084,.057,.137),bone)
        for i in range(4):
            shin.bar((s*(.198+.023*i),.069,.067),(s*(.188+.035*i),.033,.244-i*.014),.023,.017,ivory,4,True)
    spine.rim([(-.21,1.104,.132),(.045,1.029,.203),(.234,1.122,.126)],.029,tan,5)
    spine.bar((.069,1.029,.203),(.103,.794,.231),.031,.037,leather,6)


@model("pillar")
def pillar():
    p=Part("ClusteredPier")
    p.loft([(0,.812,.812),(.117,.812,.812),(.194,.733,.733),(.321,.733,.733),
            (.42,.637,.637),(.52,.657,.657),(.568,.568,.568)],
           [ash,stone2,stone,stone2,trim,stone],8,pi/8)
    for i in range(5):
        y=.56+.665*i
        p.loft([(y,.474,.474),(y+.025,.515,.515),(y+.624,.515,.515),
                (y+.656,.474,.474)], [ash,(stone,stone,stone2),stone2],8,pi/8,caps='')
    for i in range(4):
        a=tau*i/4
        x,z=sin(a)*.456,cos(a)*.456
        p.loft([(.465,.149,.149,x,z),(.58,.138,.138,x,z),(.704,.119,.119,x,z),
                (3.739,.119,.119,x,z),(3.872,.15,.15,x,z),(4.07,.182,.182,x,z)],
               [ash,trim,stone2,ash,trim],5,caps='')
    p.loft([(3.799,.544,.544),(3.928,.661,.661),(4.05,.661,.661),
            (4.124,.718,.718),(4.252,.718,.718),(4.301,.562,.562)],
           [stone,ash,stone2,trim,stone],8,pi/8)
    p.loft([(4.246,.555,.555),(4.803,.655,.655),(5.201,1.023,1.023),
            (5.421,1.346,1.346),(5.579,1.369,1.369)], [ash,stone,stone2,stone],8,pi/8)
    for i in range(8):
        a=tau*i/8
        def rad(s,h):
            return (s*sin(a),h,s*cos(a))
        lines=[[rad(.416,4.171),rad(.628,4.819),rad(1,5.217),rad(1.471,5.477)],
               [rad(.401,4.188),rad(.505,4.889),rad(.875,5.293),rad(1.46,5.594)]]
        for row,r,col in zip(lines,[.141,.232],[trim,stone]):
            p.rim(row,r,col,5)
    p.loft([(5.477,1.527,1.527),(5.557,1.554,1.554),(5.694,1.543,1.543)],
           [stone2,stone],8,pi/8)
    p.loft([(0,.492,.492),(5.61,.492,.492)],[darkstone],8,caps='')


@model("brazier")
def brazier():
    p=Part("Tripod")
    for i in range(3):
        a=tau*i/3
        def rad(s,h):
            return (s*sin(a),h,s*cos(a))
        path=[rad(.499,.033),rad(.383,.082),rad(.267,.673),rad(.363,1.111),rad(.499,1.316)]
        for j in range(4):
            p.bar(path[j],path[j+1],[.081,.061,.057,.062][j],
                  [.071,.054,.051,.044][j],iron,4,True,pi/4)
        p.gem(rad(.401,1.185),(.042,.042,.039),brass,4)
    p.loft([(.542,.286,.286),(.558,.303,.303),(.635,.303,.303),
            (.648,.29,.29),(.632,.268,.268),(.549,.268,.268),(.542,.286,.286)],
           [plate,bronze,steel,iron,iron,iron],9,caps='')
    p.loft([(.861,.167,.167),(.952,.317,.317),(1.156,.462,.462),
            (1.274,.479,.479),(1.294,.487,.487),(1.324,.417,.417),(1.186,.327,.327)],
           [bronze,iron,bronze,plate,shade,rust],8,pi/8)
    for i in range(8):
        a=tau*i/8+pi/8
        p.bar((.442*sin(a),1.121,.442*cos(a)),(.533*sin(a),1.474,.533*cos(a)),.043,.062,iron,4,True,pi/4)
        p.gem((.494*sin(a),1.257,.494*cos(a)),(.033,.034,.033),brass,4)
    for j in range(9):
        a=tau*j/9
        p.gem((.245*sin(a),1.265,.245*cos(a)),(.12,.057,.09),rng.choice([rust,bronze,fire]),5)
    # Separated tongues permit independent scale, sway and emissive flicker.
    for i in range(4):
        a=tau*i/3
        x,z=(sin(a)*.181,cos(a)*.181) if i else (0,0)
        f=Part("Flame"+str(i),(x,1.239,z),p)
        w=.206 if not i else .116
        h=.893 if not i else rng.uniform(.376,.624)
        f.loft([(1.216,w*.633,w*.633,x,z),(1.255+h*.229,w,w,x+.05,z),
                (1.24+h*.511,w*.766,w*.766,x-.034,z-.04),
                (1.24+h*.775,.31*w,w*.31,x+.063,z),(1.24+h,0,0,x-.059,z+.012)],
               [core,"ffbe33","ff8a10","ff5805"],6,caps='')


def arch_xy(t,width,spring,rise,offset=0):
    # Two tangent arcs meet at a point, with concentric outer stonework.
    c=(rise**2-width**2)/(2*width)
    a=math.atan2(rise,c)*abs(t)
    return ((1 if t>=0 else -1)*((width+c+offset)*cos(a)-c),spring+(width+c+offset)*sin(a))


@model("gate")
def gate():
    p=Part("LancetFrame")
    h,w,r=3.044,1.586,1.964
    for s in (-1,1):
        x=s*(w+.265)
        p.loft([(0,.469,.507,x),(.387,.432,.465,x),(.472,.361,.409,x),
                (2.859,.361,.409,x),(2.898,.437,.467,x),(3.066,.437,.467,x)],
               [ash,trim,stone,stone2,trim],4,pi/4)
        for j in range(4):
            y=.475+.59*j
            p.loft([(y,.333,.408,x),(y+.027,.379,.433,x),
                    (y+.551,.379,.433,x),(y+.576,.336,.411,x)],
                   [ash,(stone,stone2),stone2],4,pi/4,caps='')
        p.bar((w*s,0,.174),(w*s,h,.174),.131,.131,ash,6)
        for j in range(7):
            def section(t):
                pts=[]
                for off,d in [(-.081,-.317),(-.081,.117),(.022,.176),(.054,.296),(.442,.296),(.505,.178),(.505,-.323)]:
                    u,v=arch_xy(t,w,h,r,off)
                    pts.append((s*u,v,d))
                return pts
            a=section((j+.012)/7)
            b=section((j+.989)/7)
            for k,c in enumerate([ash,trim,stone2,rng.choice([stone,stone2,stone]),trim,ash]):
                p.face([a[k],a[k+1],b[k+1],b[k]],c)
            p.face([a[0],a[1],a[4],a[-1]],darkstone)
            p.face([b[0],b[1],b[4],b[-1]],darkstone)
        door=Part("Leaf"+("L" if s==-1 else "R"),(s*w,0,0),p)
        def at(x):
            c=(r*r-w*w)/(2*w)
            return h+math.sqrt(max(0,(w+c)**2-(x+c)**2))
        # Blackened lower panels with a barred traceried lunette.
        for k in range(5):
            a=k*w/5+.014
            b=(k+1)*w/5-.01
            door.face([(s*a,0,-.03),(s*b,0,-.03),(s*b,2.783,-.03),
                       (s*a,2.783,-.03)],(soot,iron,"312931","3b3336"))
            door.bar((s*a,0,.009),(s*a,at(a),.009),.067 if not k else .042,
                     .068 if not k else .051,plate if not k else iron,4,True,pi/4)
            if k:
                door.gem((s*a,at(a)-.297,.013),(.071,.188,.082),bronze,4)
        for y in (.168,.791,2.483,3.15):
            door.bar((s*.039,y,.042),(s*w,y,.042),.083,.116,iron,4,False,pi/4)
            for k in range(3):
                door.gem((s*(.183+k*.59),y,.117),(.037,.039,.026),steel,4)
        for y in (.8,2.486):
            door.plate([(s*1.614,y-.107),(s*.96,y-.092),(s*.783,y),(s*.96,y+.092),(s*1.614,y+.107)],
                       .145,.06,plate,iron)
            door.gem((s*1.066,y,.155),(.052,.052,.021),brass,5)
        for off,col,sz in [(-.123,plate,.084),(-.252,bronze,.05)]:
            arc=[(s*x,y,.061) for x,y in [arch_xy(j/8,w,h,r,off) for j in range(9)]]
            door.rim(arc,sz,col,4)
        # Recessed dark backing remains behind the grille; moves with the leaf.
        for j in range(8):
            u,y=arch_xy(j/8,w,h,r)
            v,b=arch_xy((j+1)/8,w,h,r)
            door.face([(s*u,0,-.152),(s*v,0,-.152),(s*v,b,-.152),(s*u,y,-.152)],"0d0b19")
    seal=Part("Seal",(0,2.48,.193),p)
    for i in range(12):
        a,b=tau*i/12,tau*(i+1)/12
        def on(t,r,z):
            return (r*sin(t),2.48+r*cos(t),z)
        seal.face([(0,2.48,.21),on(a,.473,.211),on(b,.473,.211)],"31171f")
        seal.bar(on(a,.469,.213),on(b,.469,.213),.051,.051,bronze,4)
    for i in range(4):
        a=tau*i/4
        seal.face([on(a-.52,.353,.227),on(a,.792,.229),on(a+.52,.353,.227)],bronze)


def censer(parent,pos,r=.235,name="Censer",spiked=True):
    x,y,z=pos
    ball=Part(name,pos,parent)
    def band(h,s):
        return (y+h*r,r*s,r*s,x,z)
    ball.loft([band(-1.1,.22),band(-.56,.879),band(-.136,1),
               band(0,1.094),band(.13,1),band(.581,.829),band(1,.27),band(1.124,.195)],
              [bronze,iron,brass,plate,iron,bronze,plate],6)
    for i in range(6):
        a=tau*i/6
        d=V((sin(a),0,cos(a)))
        if spiked:
            ball.bar(V(pos)+d*(1.012*r),V(pos)+d*(1.563*r),r*.154,0,steel,4)
        u=V((sin(a+pi/6),0,cos(a+pi/6)))
        for j in (-1,1):
            center=V(pos)+u*(.848*r)+V((0,j*r*.414,0))
            ball.gem(center,(r*.153,r*.167,r*.153),core,4)
    if spiked:
        ball.bar((x,y-1.07*r,z),(x,y-1.56*r,z),r*.197,0,steel,5)
    return ball


@model("zealot")
def zealot():
    spine=Part("Spine",(0,1,0))
    head=Part("Hood",(0,1.821,0),spine)
    def vplate(v,i,j,a):
        v.y-=max(cos(a),0)**6*.101
        return v
    spine.loft([(.883,.336,.24),(1.122,.342,.253),(1.156,.396,.311),(1.217,.412,.313),
                (1.243,.427,.328),(1.483,.502,.367),(1.525,.526,.382),(1.722,.482,.35),
                (1.841,.344,.281),(1.884,.26,.238)],
               [coal,bronze,plate,brass,iron,brass,plate,steel,iron],8,warp=vplate)
    spine.loft([(.96,.382,.287),(1.031,.369,.267),(1.129,.354,.258)],[plate,leather],8,caps='')
    spine.gem((0,1.442,.383),(.097,.154,.038),brass,4)
    spine.face([(-.189,.989,.237),(0,.471,.312),(.069,.612,.331),(.167,.564,.297),(.193,1.056,.22)],hide)
    head.loft([(1.776,.174,.184),(1.856,.21,.227),(2.066,.221,.237),(2.146,.186,.172),
               (2.202,.08,.1)], [iron,plate,steel,plate],8,warp=vplate)
    head.bar((0,2.117,.012),(0,2.409,.028),.062,0,brass,5)
    head.plate([(-.033,1.759),(.033,1.759),(.033,2.029),(-.033,2.029)],.251,.057,black)
    for s in (-1,1):
        head.face([(0,1.949,.261),(s*.206,2.025,.146),(s*.199,2.079,.147),(0,2.023,.262)],black)
        head.rim([(s*.216,2.067,.132),(s*.038,1.987,.256),(s*.035,1.755,.251)],.017,gold,4)
        head.bar((s*.147,2.116,.054),(s*.29,2.263,.101),.051,0,steel,4)
        arm=Part("Arm"+label_for(s),(s*.456,1.685,0),spine)
        arm.loft([(1.228,.129,.144,s*.638),(1.329,.172,.151,s*.603),(1.442,.159,.132,s*.569),
                  (1.524,.211,.235,s*.518),(1.557,.249,.277,s*.508),(1.621,.29,.331,s*.489),
                  (1.82,.218,.245,s*.443),(1.926,.133,.159,s*.405)],
                 [iron,leather,plate,iron,gold,plate,steel],7,
                 warp=lambda v,i,j,a:v+V((0, (.513-s*v.x)*.321 if j>=3 else 0,0)))
        for j in range(3):
            arm.bar((s*(.492+j*.081),1.829-.051*j,.081*(1-j)),(s*(.614+j*.157),2.101-.095*j,.114*(1-j)),.079,0,steel,5)
        fore=Part("Fore"+label_for(s),(s*.631,1.321,0),arm)
        fore.loft([(.874,.107,.118,s*.684,.161),(.974,.13,.143,s*.678,.14),(1.032,.121,.137,s*.672,.123),
                  (1.064,.143,.149,s*.665,.11),(1.241,.166,.152,s*.642,.051),
                  (1.273,.167,.16,s*.636,.038),(1.356,.124,.113,s*.632,.023)],
                 [plate,iron,brass,plate,brass,iron],6)
        Part("Hand"+label_for(s),(s*.681,.953,.19),fore)
        leg=Part("Leg"+label_for(s),(s*.205,.948,0))
        leg.loft([(.488,.143,.163,s*.239,.017),(.759,.184,.166,s*.227),(.967,.195,.198,s*.197)],
                 [coal,hide],6,caps='')
        shin=Part("Shin"+label_for(s),(s*.255,.515,0),leg)
        shin.loft([(.01,.176,.259,s*.295,.086),(.092,.179,.262,s*.293,.081),(.166,.138,.159,s*.288,.012),
                   (.249,.122,.146,s*.279),(.442,.156,.143,s*.268),(.486,.171,.172,s*.253),
                   (.581,.164,.194,s*.253,.012)], [iron,steel,bronze,iron,brass,plate],6,caps='b')
        shin.gem((s*.258,.535,.124),(.151,.172,.121),plate,5)
        for j in range(2):
            y=.679+j*.155
            a=[(s*.179,y+.033,.235),(s*.409,y,.197),(s*.461,y,-.091),(s*.36,y,-.201)]
            spine.strip(a,[(x*.844,h+.201,z*.934) for x,h,z in a],iron if not j else plate)
            spine.strip(a,[(x,h+.025,z+.002) for x,h,z in a],brass)
            spine.gem((s*.319,y+.069,.23),(.024,.024,.022),gold,4)
    pt=(-.681,.953,.19)
    chain=Part("Chain",pt,parts["HandR"])
    chain.bar((-.681,.88,.01),(-.681,1.026,.398),.041,.041,leather,5,True)
    for j in range(5):
        y=.994-.131*j
        w=.059
        line=[(-.681,y,.388),(-.681+w,y-.075,.388),(-.681,y-.153,.388),(-.681-w,y-.075,.388)]
        if j%2:
            line=[(-.681,h,.388+x+.681) for x,h,z in line]
        chain.rim(line,.017,plate,3,True)
    censer(chain,(-.681,.111,.388),.221)


def label_for(side):
    return "L" if side>0 else "R"


def mendicant(floating=False):
    robe=Part("Spine",(0,.997,0))
    face=Part("Hood",(0,1.761,.086),robe)
    dark="222537" if floating else "442433"
    gown="414264" if floating else "683043"
    light="849fc2" if floating else brass
    hood(face,1.08,-.133,not floating)
    if floating:
        for s in (-1,1):
            face.gem((s*.053,1.94,.24),(.036,.044,.038),core,4)
    def warp(v,i,j,a):
        if not j:
            v.y+=.202*(i%2)+rng.random()*.163
        if j<4:
            v.z-=.057*(i%2)
            if floating:
                v.z-=.394*(1-j/4)
        return v
    robe.loft([(.126,.522,.359),(.529,.422,.319),(.571,.403,.318),(.976,.283,.181),
               (1.102,.208,.183),(1.174,.214,.162),(1.568,.324,.211),(1.674,.49,.259),
               (1.706,.476,.243),(1.761,.284,.181),(1.832,.216,.174)],
               [(dark,gown),light,dark,gown,brass,dark,gown,light,gown,coal],14,caps='',warp=warp)
    tattered(robe,1.694,1.352,.51,(dark,gown,soot),-.2)
    for s in (-1,1):
        arm=Part("Arm"+label_for(s),(s*.327,1.592,0),robe)
        arm.loft([(1.104,.163,.163,s*.477),(1.207,.141,.149,s*.449),(1.476,.104,.138,s*.404),
                  (1.614,.182,.158,s*.365),(1.712,.097,.139,s*.286)], [light,dark,gown,coal],6)
        fore=Part("Fore"+label_for(s),(s*.462,1.244,.014),arm)
        fore.bar((s*.476,1.229,.026),(s*.491,.934,.194),.063,.039,bone,6)
        fore.gem((s*.492,.927,.213),(.081,.111,.069),bone,6)
        for j in range(3):
            fore.bar((s*.509,.963,.179+j*.047),(s*.541,.822,.228+j*.041),.017,.013,ivory,4)
        Part("Hand"+label_for(s),(s*.502,.913,.228),fore)
        leg=Part("Leg"+label_for(s),(s*.129,.913,0))
        shin=Part("Shin"+label_for(s),(s*.157,.522,.102),leg)
        if not floating:
            shin.loft([(.018,.109,.184,s*.163,.081),(.129,.102,.163,s*.163,.032),
                       (.372,.085,.123,s*.155)], [hide,coal],6)
        for j in range(2 if floating else 1):
            x=.053+j*.094
            robe.rim([(s*(x+.102),1.702,.21),(s*x,1.3,.222),(s*x,1.006,.204),
                      (s*(x+.049),.675,.339),(s*(x+.097),.398,.398)],.017,light,4)
        if floating:
            for j in range(3):
                robe.face([(s*(.218+.065*j),1.703,0),(s*(.453+.052*j),1.683,-.118),
                           (s*(.536+.121*j),1.113-.262*j,-.648)],gown if j%2 else dark)
    robe.gem((0,1.615,.273),(.106,.128,.039),light,5)
    if floating:
        chain=Part("Chain",(-.502,.913,.228),parts["HandR"])
        chain.rim([(-.502,.942,.228),(-.504,.773,.297),(-.471,.723,.31)],.026,brass,5)
        censer(chain,(-.466,.501,.319),.207,"Oracle",False)
    else:
        staff=Part("Staff",(-.502,.913,.228),parts["HandR"])
        staff.bar((-.502,.01,.228),(-.502,2.17,.228),.034,.053,bronze,7,True)
        for y in [.061,1.524,1.871]:
            staff.bar((-.502,y,.228),(-.502,y+.071,.228),.073,.062,brass,6)
        for s in (-1,1):
            staff.rim([(-.52,1.87,.227),(-.52+s*.271,2.105,.227),
                       (-.52+s*.219,2.476,.227),(-.52,2.721,.227)],.034,iron,4)
        staff.gem((-.52,2.7,.227),(.091,.137,.069),gold,4)
        lamp(staff,(-.52,2.56,.227),1.31,"Beacon")


@model("acolyte")
def acolyte():
    mendicant(False)


@model("wraith")
def wraith():
    mendicant(True)


@model("gargoyle")
def gargoyle():
    body=Part("Spine",(0,.581,-.107))
    body.loft([(.377,.182,.327,0,-.124),(.492,.326,.504,0,-.083),
               (.722,.391,.581),(.945,.418,.429,0,.121),(1.107,.236,.292,0,.155)],
              [darkstone,ash,stone,stone2],8)
    for i in range(6):
        body.bar((0,1.049-i*.08,.137-i*.106),(0,1.269-i*.077,-.065-i*.134),.093,0,iron,5)
    tail=Part("Tail",(0,.529,-.458),body)
    tail.rim([(0,.529,-.458),(-.034,.304,-.864),(.146,.208,-1.231),(.376,.361,-1.398)],.074,ash,6)
    tail.gem((.374,.386,-1.4),(.106,.123,.097),plate,5)
    face=Part("Hood",(0,.874,.376),body)
    face.loft([(.591,.112,.129,0,.683),(.678,.17,.203,0,.74),(.733,.189,.214,0,.751),
               (.829,.239,.206,0,.669),(.954,.267,.245,0,.602),(1.117,.284,.22,0,.519),
               (1.162,.159,.141,0,.491)],[iron,black,stone2,ash,stone,stone2],7)
    for s in (-1,1):
        face.bar((s*.167,1.074,.546),(s*.318,1.342,.381),.099,.062,plate,6)
        face.bar((s*.318,1.342,.381),(s*.319,1.611,.205),.064,0,steel,6)
        face.bar((s*.203,.983,.466),(s*.432,1.139,.23),.091,0,ash,4)
        face.gem((s*.128,.958,.802),(.073,.051,.046),fire,5)
        face.bar((s*.236,1.104,.703),(s*.035,.974,.855),.063,.057,darkstone,4)
        for i in range(3):
            face.bar((s*(.049+i*.05),.771,.929-i*.025),(s*(.046+i*.051),.619+.033*i,.939-i*.021),.028,0,ivory,4)
        wing=Part("Wing"+label_for(s),(s*.283,.958,-.131),body)
        root=(s*.284,1.012,-.073)
        elbow=(s*.652,1.466,-.483)
        wing.bar(root,elbow,.104,.077,stone2,6)
        wing.bar(elbow,(s*.727,1.742,-.586),.099,0,plate,5)
        line=[(s*.39,.709,-.665),(s*.689,.532,-1.146),(s*1.026,.754,-1.071),(s*1.37,1.204,-.859),(s*1.19,1.547,-.543)]
        for j,p in enumerate(line):
            wing.bar(elbow,p,.062,.028,stone,5)
            if j:
                mid=(V(p)+V(line[j-1]))*.354+V(elbow)*.292
                wing.face([elbow,p,mid],ash)
                wing.face([elbow,mid,line[j-1]],darkstone)
        wing.face([elbow,line[0],root],iron)
        for prefix,z in [("Arm",.431),("Leg",-.438)]:
            arm=Part(prefix+label_for(s),(s*.327,.739,z),body)
            elbow=(s*.491,.431,z-.151 if z>0 else z+.232)
            arm.bar((s*.33,.746,z),elbow,.166,.119,stone,6,True)
            arm.gem((s*.364,.776,z),(.205,.214,.201),stone2,6)
            fore=Part(("Fore" if z>0 else "Shin")+label_for(s),elbow,arm)
            wrist=(s*.451,.112,z+.15 if z>0 else z-.046)
            fore.bar(elbow,wrist,.112,.076,ash,6)
            fore.gem(elbow,(.118,.13,.136),plate,5)
            fore.gem(wrist,(.149,.102,.177),stone,6)
            for j in range(3):
                off=.079*(j-1)
                fore.bar(V(wrist)+V((off,0,.036)),V(wrist)+V((off*1.286,-.094,.271)),.057,0,trim,4)


@model("dagger")
def dagger():
    p=Part("VotiveKnife")
    grip(p,.034,.196)
    for s in (-1,1):
        p.bar((0,.152,0),(s*.148,.201,0),.052,.036,iron,6,True)
        p.gem((s*.148,.202,0),(.029,.043,.034),plate,5)
        p.bar((0,.173,0),(s*.142,.219,0),.019,.014,steel,4)
    p.gem((0,.163,0),(.057,.068,.055),brass,6)
    blade(p,[(0,.196,.053),(.019,.298,.061),(.031,.424,.112),(.011,.453,.087),
             (.006,.529,.093),(-.014,.637,.088),(-.049,.759,.074),
             (-.107,.872,.041),(-.202,.991,0)],
          [(-1,0),(-.647,.848),(-.112,1),(.132,.701),(.692,.611),(1,0)],
          [edge,steel,plate,steel,edge],.041)


@model("scythe")
def scythe():
    p=Part("AshReaper")
    p.loft([(-.884,.074,.072,-.139),(-.767,.053,.054,-.099),
            (-.368,.041,.042,-.011),(.321,.043,.043),(.388,.048,.053),
            (.734,.051,.051,.034),(1.231,.046,.047,.159),
            (1.486,.054,.052,.192),(1.537,.065,.061,.197)],
           [plate,wood,bark,brass,wood,wood,bronze,steel],7)
    for i in range(6):
        y=-.225+i*.084
        p.bar((0,y,0),(0,y+.063,0),.048,.046,leather,6)
    p.bar((.133,1.168,0),(.201,1.498,0),.092,.089,plate,6,True)
    # Radial cross sections form an uneven, sharpened hook.
    path=[(.501,1.193,.0),(.412,1.321,.057),(.23,1.396,.091),(.091,1.394,.102),
          (-.131,1.418,.104),(-.287,1.418,.115),(-.581,1.369,.112),
          (-.787,1.267,.096),(-.955,1.136,.068),(-1.146,.851,.0)]
    for s in (-1,1):
        last=None
        for i,(x,y,w) in enumerate(path):
            d=min(1,w*10.)
            r=[(x,y+w,.0),(x,y+w*.51,d*.038*s),(x,y-w*.484,d*.056*s),
               (x+.019*d,y-w*.873,d*.016*s),(x+.017*d,y-w,.0)]
            if last:
                for j,c in enumerate([plate,(steel,plate,shade),steel,edge]):
                    p.face([last[j],last[j+1],r[j+1],r[j]],c)
            last=r
    chain=Part("Thurible",(.319,1.294,0),p)
    for i in range(4):
        h=1.293-.09*i
        chain.rim([(.319,h,0),(.353,h-.049,0),(.319,h-.104,0),(.285,h-.049,0)],.009,iron,3,True)
    for i in range(3):
        a=tau*i/3
        chain.bar((.319,.953,0),(.319+.111*sin(a),.638,.111*cos(a)),.009,.008,bronze,4)
    censer(chain,(.319,.559,0),.115,"Incense",False)
    chain.bar((.319,.429,0),(.319,.369,0),.041,.087,brass,6,True)


@model("effigy")
def effigy():
    p=Part("StoneMartyr")
    p.loft([(.0,.613,.613),(.103,.599,.599),(.219,.519,.519),(.259,.403,.403),
            (.441,.289,.243),(.852,.255,.241),(1.074,.311,.263),
            (1.518,.468,.257),(1.704,.381,.189),(1.777,.154,.153)],
           [ash,stone2,stone,trim,stone,ash,stone2,stone,ash],8)
    p.loft([(1.73,.141,.125),(1.808,.201,.233),(2.125,.217,.252),(2.194,.142,.161),
            (2.254,0,0)], [stone,stone2,trim,stone],7)
    p.bar((-.729,1.502,0),(.729,1.502,0),.099,.099,wood,7,True)
    for s in (-1,1):
        p.loft([(1.105,.114,.121,s*.539),(1.34,.132,.165,s*.481),
                (1.427,.215,.204,s*.465),(1.506,.225,.238,s*.451),
                (1.654,.146,.176,s*.394),(1.715,.092,.112,s*.332)],
               [stone,ash,brass,stone,stone2],7)
        p.bar((s*.542,1.12,0),(s*.513,.869,.149),.112,.089,ash,6,True)
    for z,r,c in [(.186,.392,bronze),(.212,.351,leather),(.239,.249,brass),(.264,.221,garnet),(.289,.096,gold)]:
        p.bar((0,1.376,z),(0,1.376,z+.064),r,r,c,12,True)
    for i in range(8):
        a=tau*i/8
        p.gem((.341*sin(a),1.376+.341*cos(a),.293),(.032,.038,.031),brass,4)


@model("malakor")
def malakor():
    # A towering, decayed prelate with a split mitre and a broken sun nimbus.
    p=Part("Spine",(0,1.417,0))
    face=Part("Hood",(0,2.408,.019),p)
    def hem(v,i,j,a):
        if j<4:
            v.z-=.052*(i%2)
        if not j:
            v.y+=.106*(i%2)
        if j>=6:
            v.y-=.173*max(cos(a),0)**7
        return v
    p.loft([(.034,.747,.566),(.226,.751,.541),(.289,.691,.534),(.732,.585,.439),
            (1.312,.412,.261),(1.503,.436,.309),(1.651,.427,.34),
            (1.836,.488,.349),(2.124,.596,.347),(2.195,.711,.459),
            (2.26,.718,.438),(2.38,.383,.228),(2.522,.218,.181)],
           [(soot,coal),brass,(wine,garnet),wine,hide,brass,iron,plate,garnet,gold,wine,coal],12,caps='',warp=hem)
    p.gem((0,2.024,.437),(.159,.193,.069),brass,5)
    p.gem((0,2.024,.489),(.091,.117,.059),fire,5)
    skull(face,-.023,1.361)
    face.loft([(2.42,.173,.129,0,-.132),(2.681,.296,.187,0,-.081),
               (2.789,.282,.275),(2.844,.293,.253),(3.071,.349,.276),
               (3.511,0,.113,0,.019)], [coal,iron,brass,wine,scarlet],8,caps='')
    for s in (-1,1):
        face.rim([(s*.214,2.78,.17),(s*.284,3.023,.166),(0,3.511,.098)],.029,gold,5)
        face.gem((s*.244,2.734,.11),(.066,.097,.04),brass,4)
    face.bar((0,2.829,.262),(0,3.482,.144),.024,.036,brass,4)
    face.gem((0,3.042,.267),(.088,.163,.037),gold,4)
    for i in range(16):
        def nimbus(angle,r):
            return (sin(angle)*r,2.793+cos(angle)*r,-.264)
        a=tau*i/16
        if i not in (3,9,15):
            face.bar(nimbus(a,.661),nimbus(a+tau/16,.661),.024,.031,brass,4)
        if cos(a)>-.72:
            face.bar(nimbus(a,.619),nimbus(a,.914 if i%2==0 else .794),.052,0,gold,4)
    cloak=Part("Cape",(0,2.316,-.339),p)
    tattered(cloak,2.306,2.182,.739,(garnet,wine,scarlet),-.339,13)
    for s in (-1,1):
        arm=Part("Arm"+label_for(s),(s*.592,2.171,.0),p)
        arm.loft([(1.483,.229,.221,s*.733),(1.556,.221,.223,s*.721),
                  (1.971,.19,.196,s*.673),(2.052,.303,.291,s*.65),
                  (2.126,.297,.308,s*.656),(2.341,.207,.238,s*.58),(2.415,.108,.152,s*.512)],
                 [brass,wine,iron,gold,plate,brass],6)
        fore=Part("Fore"+label_for(s),(s*.732,1.618,.027),arm)
        fore.bar((s*.732,1.628,.031),(s*.744,1.176,.251),.091,.067,bone,5)
        fore.gem((s*.742,1.147,.267),(.117,.148,.097),ivory,5)
        for i in range(4):
            fore.bar((s*.769,1.161,.222+.042*i),(s*.725,.993,.287+.037*i),.024,.017,bone,4)
        Part("Hand"+label_for(s),(s*.748,1.13,.269),fore)
        leg=Part("Leg"+label_for(s),(s*.195,1.27,0),p)
        Part("Shin"+label_for(s),(s*.225,.637,0),leg)
        a=[(s*.172,2.198,.424),(s*.154,1.624,.327),(s*.163,1.208,.333),
           (s*.235,.549,.523),(s*.286,.198,.55)]
        b=[(x+s*.184,h+.011,z-.054) for x,h,z in a]
        p.strip(a,b,"392034")
        p.rim(a,.02,brass,4)
        p.rim(b,.016,brass,4)
        for x,h,z in a[1:]:
            p.gem((x+s*.072,h+.169,z+.014),(.067,.081,.02),gold,4)
    rod=Part("Crozier",(-.748,1.13,.269),parts["HandR"])
    rod.bar((-.748,.013,.269),(-.748,2.611,.269),.061,.045,bronze,7,True)
    for y in [.107,.856,1.289,2.326]:
        rod.bar((-.748,y,.269),(-.748,y+.107,.269),.089,.077,brass,7)
    for s in (-1,1):
        rod.rim([(-.748,2.441,.269),(-.748+s*.322,2.792,.269),
                 (-.748+s*.279,3.038,.269),(-.748,3.318,.269)],.041,brass,5)
        rod.bar((-.748+s*.302,2.832,.269),(-.748+s*.456,3.106,.269),.084,0,plate,4)
    rod.gem((-.748,2.874,.269),(.16,.261,.16),fire,6)


def build_all():
    for name,fun in catalog.items():
        if not ONLY or name in ONLY:
            export(name,fun)
    if set(ONLY)-set(catalog):
        raise ValueError("Unknown asset name")


if __name__ == "__main__":
    build_all()

