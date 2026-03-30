(definestring,hanoi,
<(if,(equal,$1,1),
<(writestring,Move ring from $2 to $3.)>,
<(hanoi,(subtract,$1,1),$2,$4,$3)
(writestring,Move ring from $2 to $3.)
(hanoi,(subtract,$1,1),$4,$3,$2)>
)>
)‘

Params: 
$1 = number of rings
$2 = src pole
$3 = dest pole
$4 = aux pole

Example call: (hanoi,1,Pole A,Pole B,Pole C)‘