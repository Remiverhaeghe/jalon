"""Assemble docs/parcours.html : le plan des écrans de l'appli (captures de test/captures/png/flow
reliées par flow.json). Usage : python3 tool/parcours.py DOSSIER_DES_CAPTURES SORTIE.html [NOM_DE_L_APPLI]"""
import json,base64,io,os,sys
from PIL import Image, ImageDraw
D=sys.argv[1]; out=sys.argv[2]; app=sys.argv[3] if len(sys.argv)>3 else 'Jalon'
nodes=json.load(open(f'{D}/flow.json'))
src_file=os.path.join(os.path.dirname(os.path.abspath(__file__)),'parcours_sources.json')
sources=json.load(open(src_file,encoding='utf-8')) if os.path.exists(src_file) else {}
fields_file=os.path.join(os.path.dirname(os.path.abspath(__file__)),'parcours_champs.json')
fields=json.load(open(fields_file,encoding='utf-8')) if os.path.exists(fields_file) else {}
for n in nodes:
    im=Image.open(f"{D}/flow/{n['id']}.png").convert('RGB')
    w=300; h=round(im.height*w/im.width)
    im=im.resize((w,h),Image.LANCZOS)
    t=n.get('tap')
    if t and n.get('kind')=='modal':
        # Le bouton touché pour ouvrir la fenêtre, entouré sur sa capture
        x0,y0=t[0]*w,t[1]*h; x1,y1=x0+t[2]*w,y0+t[3]*h
        ImageDraw.Draw(im).rounded_rectangle([x0-3,y0-3,x1+3,y1+3],radius=10,outline=(230,60,40),width=3)
    b=io.BytesIO(); im.save(b,'JPEG',quality=72)
    n['img']='data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
    n['src']=sources.get(n['title'],[])
    n['fields']=fields.get(n['title'],[])
    n['short']=(n['title'][:46]+'…') if len(n['title'])>46 else n['title']
html=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'parcours_modele.html'),encoding='utf-8').read().replace('__APP__',app).replace('__DATA__',json.dumps(nodes,ensure_ascii=False))
open(out,'w',encoding='utf-8').write(html)
print(len(html)//1024,'Ko')
