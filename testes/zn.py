import struct,zlib,json,sys
def le(p):
    b=open(p,'rb').read(); assert b[:4]==b'ZN01'; T=struct.unpack('<I',b[4:8])[0]; o=8; B=[]
    for k in range(6): n,c=struct.unpack('<II',b[o:o+8]); o+=8; B.append(zlib.decompress(b[o:o+c])); o+=c
    return T,B,json.loads(B[4])
