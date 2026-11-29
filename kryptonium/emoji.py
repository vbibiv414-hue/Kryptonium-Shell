import sys,unicodedata
q=" ".join(sys.argv[1:]).lower().split()
R=list(range(0x1F300,0x1F650))+list(range(0x1F680,0x1F6D8))+list(range(0x1F900,0x1FA00))+list(range(0x2600,0x27C0))+[0x2764,0x2B50,0x2705,0x274C,0x2728]
out=[]
for c in R:
    try: n=unicodedata.name(chr(c)).lower()
    except ValueError: continue
    if all(w in n for w in q):
        out.append(chr(c)+"\t"+n)
        if len(out)>=40: break
print("\n".join(out))
