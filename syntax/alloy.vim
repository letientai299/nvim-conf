if exists('b:current_syntax')
  finish
endif

syntax keyword alloyDeclaration module open as sig enum extends abstract var fact pred fun assert run check
syntax keyword alloyKeyword let for but exactly disj set seq Int sum
syntax keyword alloyOperator all no some lone one not and or iff implies in else
syntax keyword alloyTemporal always eventually after before historically once until releases since triggered steps
syntax keyword alloyConstant univ iden none
syntax match alloyOperator /[!@#&*+\/:^~|=><'.-]\+/
syntax match alloyNumber /\<\d[0-9_]*\>/
syntax region alloyString start=/"/ skip=/\\./ end=/"/
syntax match alloyComment +//.*$+
syntax match alloyComment /--.*$/
syntax region alloyComment start=+/\*+ end=+\*/+

highlight default link alloyDeclaration Keyword
highlight default link alloyKeyword Keyword
highlight default link alloyOperator Operator
highlight default link alloyTemporal Operator
highlight default link alloyConstant Constant
highlight default link alloyNumber Number
highlight default link alloyString String
highlight default link alloyComment Comment

let b:current_syntax = 'alloy'
