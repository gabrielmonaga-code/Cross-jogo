W=26; H=64
G=[['.']*W for _ in range(H)]
def put(y,x,s):
    for i,c in enumerate(s):
        if c!=' ' and 0<=x+i<W: G[y][x+i]=c
# ---- cabeça (linhas 0-8), voltada para a direita
head=[
"   O.OO.O  ",
" OOJOhJOhOO",
"OhJJhJJhHJhO",
"OhJHhJhHhhhO",
"OhhHhhhsuusO",
"OhhtssssesssO",
"OhttssssssO",
".OHtssssutO",
"..OHuttttO",
]
for i,r in enumerate(head): put(i,8,r)
# ---- corpo
def L(y):  # contorno esquerdo do sobretudo
    if y==9: return 6
    if y==10: return 5
    if y==11: return 4
    if y<=20: return 3
    return 2
def R(y):  # contorno direito
    if y==9: return 18
    if y==10: return 19
    if y<=30: return 20
    return 21 if y<=46 else 21
HEM=47
for y in range(9,HEM+1):
    l=L(y); r=R(y)
    G[y][l]='O'
    # painel esquerdo (iluminado): l+1 .. 9
    for x in range(l+1,10):
        d=x-(l+1)
        G[y][x]= '5' if d==0 else ('4' if d<4 else '3')
    G[y][10]='O'
    # painel direito (sombra): 16 .. r-1
    G[y][15]='O'
    for x in range(16,r):
        d=x-16
        G[y][x]= '3' if d==0 else ('2' if x<r-1 else '1')
    G[y][r]='O'
# lapelas: borda clara junto à abertura (esq) e lapela da direita
for y in range(9,19):
    G[y][9]='5'; G[y][8]='4'
for y in range(9,17):
    G[y][16]='4' if y<13 else '3'
# entalhe da lapela
G[13][9]='O'; G[13][16]='O'
# gola alta atrás do pescoço
put(8,6,"OO4"); put(8,17,"3OO")
# ---- abertura: camisa, gravata, colete, cinto, calça (colunas 11-14)
put(9,11,"uttu")
put(10,11,"wxwx")
put(11,11,"xrRw")
put(12,11,"VrRV")
put(13,11,"VkrV")
for y in range(14,19): put(y,11,"VBrV" if y%2==0 else "VVkV")
for y in range(19,27): put(y,11,"VBVv" if y%2==1 else "VVVv")
put(27,11,"bbyb")
for y in range(28,HEM+1): put(y,11,"PqPP")
# perna direita visível na abertura mais embaixo
for y in range(38,HEM+1): G[y][13]='O'
# ---- braço esquerdo com a mão no bolso: dobra da manga e bolso
for y,x in ((12,5),(14,5),(16,5),(18,5),(20,5),(22,6),(23,6)):
    G[y][x]='2'
for y in range(13,24,2): G[y][5]='3'
put(24,5,"O11O"); put(25,5,"O112"); put(26,6,"O2")
# dobras do sobretudo
for y in range(27,HEM):
    x=6 if y<37 else 5
    G[y][x]='2'; G[y][x+1]='4'
for y in range(31,HEM):
    x=8 if y<41 else 7
    G[y][x]='2'
for y in range(30,HEM): G[y][9]='3'
for y in range(20,HEM,1):
    if y>32: G[y][17]='1' if y%9 else '2'
for y in range(34,HEM): G[y][18]='2'
# barra com borda clara
for x in range(3,10): G[HEM-1][x]='4' if G[HEM-1][x] in '35' else G[HEM-1][x]
# ---- braço direito e luva
for y in range(11,27): G[y][R(y)-1]='3' if y<26 else G[y][R(y)-1]
put(26,19,"Og"); put(26,21,"O")
put(27,19,"OgGO"); put(28,19,"OggO"); put(29,20,"OO")
# barra irregular
put(HEM,2,"OOO"); put(HEM+1,3,"OOOOOO");
for x in range(9,11): G[HEM+1][x]='O'
put(HEM+1,15,"OOOOOOO")
# ---- pernas abaixo da barra
for y in range(HEM+1,60):
    put(y,10,"OPqPO")
    put(y,15,"OpqPPO")
put(60,9,"OnNNnO"); put(60,15,"ONNNNnO")
put(61,8,"ONMMNnO"); put(61,15,"ONMMMNnO")
put(62,8,"OnNNNnO"); put(62,15,"OnNNNNnO")
put(63,8,"OOOOOOO"); put(63,15,"OOOOOOOO")
open('/tmp/px/v8.txt','w').write('\n'.join(''.join(r) for r in G[:64]))
