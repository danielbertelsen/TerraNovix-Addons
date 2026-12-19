#!/usr/bin/env python3
"""Sveiser .glb-modeller (deler like hjørnepunkter, lager indeksliste) uten å endre utseendet. Bruk: glb_sveis.py <mappe-inn> <mappe-ut>. Trenger numpy."""
import struct, json, sys, glob, os
import numpy as np
def load(p):
    d=open(p,'rb').read()
    n=struct.unpack('<I',d[12:16])[0]
    js=json.loads(d[20:20+n]); off=20+n
    bl=struct.unpack('<I',d[off:off+4])[0]; bin=d[off+8:off+8+bl]
    return js,bin
def verts(p):
    js,b=load(p); out=[]
    for m in js['meshes']:
        for pr in m['primitives']:
            a=js['accessors'][pr['attributes']['POSITION']]
            bv=js['bufferViews'][a['bufferView']]
            o=bv.get('byteOffset',0)+a.get('byteOffset',0)
            arr=np.frombuffer(b,dtype='<f4',count=a['count']*3,offset=o).reshape(-1,3)
            out.append(arr)
    return np.concatenate(out) if out else np.zeros((0,3))
def rd(js,b,i,dt,w):
    a=js['accessors'][i]; bv=js['bufferViews'][a['bufferView']]; o=bv.get('byteOffset',0)+a.get('byteOffset',0)
    return np.frombuffer(b,dt,a['count']*w,o).reshape(-1,w) if w>1 else np.frombuffer(b,dt,a['count'],o)
def optimize(path):
    js,b=load(path)
    prims=[]
    for m in js['meshes']:
        for q in m['primitives']:
            at=q['attributes']
            P=rd(js,b,at['POSITION'],'<f4',3);N=rd(js,b,at['NORMAL'],'<f4',3);T=rd(js,b,at['TEXCOORD_0'],'<f4',2)
            if 'indices' in q:
                a=js['accessors'][q['indices']]; dt={5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
                I=rd(js,b,q['indices'],dt,1).astype(np.uint32)
            else: I=np.arange(len(P),dtype=np.uint32)
            al=np.concatenate([P,N,T],1)
            u,inv=np.unique(al,axis=0,return_inverse=True)
            inv=inv.reshape(-1)
            # keep first-occurrence order
            first={}; order=[]; remap=np.zeros(len(u),np.int64)
            seen=-np.ones(len(u),np.int64); out=[]
            newidx=np.empty(len(I),np.int64)
            for k,i in enumerate(I):
                j=inv[i]
                if seen[j]<0: seen[j]=len(out); out.append(j)
                newidx[k]=seen[j]
            U=u[out]
            prims.append((U,newidx,q))
    # rebuild
    binb=bytearray(); bvs=[]; accs=[]; newm=[]
    def addbv(data,target):
        while len(binb)%4: binb.append(0)
        bvs.append({"buffer":0,"byteOffset":len(binb),"byteLength":len(data),"target":target}); binb.extend(data); return len(bvs)-1
    pi=0
    meshes=json.loads(json.dumps(js['meshes']))
    for m in meshes:
        for q in m['primitives']:
            U,idx,old=prims[pi]; pi+=1
            P=U[:,0:3].astype('<f4');N=U[:,3:6].astype('<f4');T=U[:,6:8].astype('<f4')
            ids=[]
            for arr,typ in((P,'VEC3'),(N,'VEC3'),(T,'VEC2')):
                bv=addbv(arr.tobytes(),34962)
                acc={"bufferView":bv,"componentType":5126,"count":len(arr),"type":typ}
                if arr is P: acc["min"]=[float(x) for x in P.min(0)];acc["max"]=[float(x) for x in P.max(0)]
                accs.append(acc); ids.append(len(accs)-1)
            ct,dt=(5123,'<u2') if len(U)<65536 else (5125,'<u4')
            bv=addbv(idx.astype(dt).tobytes(),34963)
            accs.append({"bufferView":bv,"componentType":ct,"count":len(idx),"type":"SCALAR"}); 
            q['attributes']={"POSITION":ids[0],"NORMAL":ids[1],"TEXCOORD_0":ids[2]}; q['indices']=len(accs)-1
    while len(binb)%4: binb.append(0)
    new=dict(js); new['meshes']=meshes; new['accessors']=accs; new['bufferViews']=bvs; new['buffers']=[{"byteLength":len(binb)}]
    j=json.dumps(new,separators=(',',':')).encode()
    while len(j)%4: j+=b' '
    total=12+8+len(j)+8+len(binb)
    return struct.pack('<III',0x46546C67,2,total)+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(binb),0x004E4942)+bytes(binb)
if __name__=='__main__':
    src,dst=sys.argv[1],sys.argv[2]; os.makedirs(dst,exist_ok=True)
    a=b=0
    for p in sorted(glob.glob(src+'/*.glb')):
        d=optimize(p); open(os.path.join(dst,os.path.basename(p)),'wb').write(d)
        a+=os.path.getsize(p); b+=len(d)
    print(a,b)
