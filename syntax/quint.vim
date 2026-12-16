if exists('b:current_syntax')
  finish
endif

syntax keyword quintDeclaration module import from export as const var val def pure nondet action temporal assume run invariant observation type
syntax keyword quintType int str bool Set List Map Rec Tup
syntax keyword quintConstant Bool Int Nat
syntax keyword quintBoolean true false
syntax keyword quintConditional if else
syntax keyword quintOperator not and or iff implies all any leadsTo
syntax match quintOperator /[+*\/%^<>=!|&'.:-]\+/
syntax match quintNumber /\<\d[0-9_]*\>/
syntax match quintNumber /\<0x[0-9a-fA-F_]\+\>/
syntax region quintString start=/"/ skip=/\\./ end=/"/
syntax match quintComment +//.*$+
syntax region quintComment start=+/\*+ end=+\*/+

highlight default link quintDeclaration Keyword
highlight default link quintType Type
highlight default link quintConstant Constant
highlight default link quintBoolean Boolean
highlight default link quintConditional Conditional
highlight default link quintOperator Operator
highlight default link quintNumber Number
highlight default link quintString String
highlight default link quintComment Comment

let b:current_syntax = 'quint'
