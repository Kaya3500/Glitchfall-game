"""Add a dark silhouette outline to 8-bit RGBA PNG sprites using stdlib only."""
import pathlib
import struct
import zlib
import sys

def paeth(a, b, c):
    p=a+b-c
    distances=(abs(p-a),abs(p-b),abs(p-c))
    return (a,b,c)[distances.index(min(distances))]

def outline(path):
    data=path.read_bytes(); pos=8; compressed=bytearray()
    while pos < len(data):
        size=struct.unpack_from('>I',data,pos)[0]; kind=data[pos+4:pos+8]; body=data[pos+8:pos+8+size]
        if kind == b'IHDR':
            w,h,depth,color,_,_,interlace=struct.unpack('>IIBBBBB',body)
        if kind == b'IDAT': compressed.extend(body)
        pos+=size+12
    if (depth,color,interlace)!=(8,6,0): raise ValueError('Expected non-interlaced RGBA PNG')
    raw=zlib.decompress(compressed); stride=w*4; rows=[]; prev=bytearray(stride); pos=0
    for y in range(h):
        f=raw[pos]; pos+=1; row=bytearray(raw[pos:pos+stride]); pos+=stride
        for x in range(stride):
            a=row[x-4] if x>=4 else 0; b=prev[x]; c=prev[x-4] if x>=4 else 0
            predictor=(0,a,b,(a+b)//2,paeth(a,b,c))[f]
            row[x]=(row[x]+predictor)&255
        rows.append(row); prev=row
    alpha=[[rows[y][x*4+3] for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if alpha[y][x] >= 220: continue
            strength=max((alpha[yy][xx] for yy in range(max(0,y-2),min(h,y+3))
                          for xx in range(max(0,x-2),min(w,x+3)) if (xx-x)**2+(yy-y)**2<=4),default=0)
            if strength > 180 and alpha[y][x] < 30:
                rows[y][x*4:x*4+4]=bytes((48,29,24,min(235,strength)))
    def chunk(kind,body):
        return struct.pack('>I',len(body))+kind+body+struct.pack('>I',zlib.crc32(kind+body)&0xffffffff)
    ihdr=struct.pack('>IIBBBBB',w,h,8,6,0,0,0)
    image=zlib.compress(b''.join(b'\0'+row for row in rows),9)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',ihdr)+chunk(b'IDAT',image)+chunk(b'IEND',b''))

if __name__ == '__main__':
    root=pathlib.Path(__file__).resolve().parents[2]
    animal=sys.argv[1] if len(sys.argv)>1 else 'minotaur'
    for sprite in (root/'assets'/'enemies'/animal).glob('*.png'): outline(sprite)
