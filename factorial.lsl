(definestring,factorial,
<(if,(or,(equal,$1,0),(equal,$1,1)),
<1>,
<(multiply,$1,(factorial,(subtract,$1,1)))>
)>
)‘

Params: 
$1 = number to calculate factorial on

Example call: (factorial,16)‘
