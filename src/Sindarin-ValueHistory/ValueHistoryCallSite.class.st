"
I am a call in a method, known only by its place in the bytecode. That is cheap to record. The source is looked up when somebody asks for it.
"
Class {
	#name : 'ValueHistoryCallSite',
	#superclass : 'Object',
	#instVars : [
		'code',
		'pc'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'instance creation' }
ValueHistoryCallSite class >> code: aCompiledCode pc: anInteger [
	"The pc is the one to continue at after the call"

	^ self new
		  setCode: aCompiledCode
		  pc: (anInteger - 1 max: aCompiledCode initialPC)
]

{ #category : 'converting' }
ValueHistoryCallSite >> asValueHistoryWriteSite [

	^ ValueHistoryWriteSite fromNode: self node
]

{ #category : 'private' }
ValueHistoryCallSite >> node [
	"Once a link change has recompiled the method, only the map that Reflectivity saved in the old code fits my pc"

	^ (code method
		   propertyAt: code bcToASTCacheKey asSymbol
		   ifAbsent: [ nil ])
		  ifNil: [ code sourceNodeForPC: pc ]
		  ifNotNil: [ :map | map nodeForPC: pc ]
]

{ #category : 'initialization' }
ValueHistoryCallSite >> setCode: aCompiledCode pc: anInteger [

	code := aCompiledCode.
	pc := anInteger
]
