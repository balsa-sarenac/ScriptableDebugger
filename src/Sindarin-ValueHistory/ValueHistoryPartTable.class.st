"
I map the parts of the tracked collections to the ValueHistoryTrackedCollection they belong to. I do not keep them alive.

I am an open hash table in two arrays, the keys being weak. A key that was collected leaves nil, but its value stays until I am rebuilt, so that later keys are still found. An entry is never removed, only given a new value.

Processes use me without a lock. The VM switches processes only at a message send or at a jump back, not between inlined tests and Array primitives, so each step that must be atomic is written without either.
"
Class {
	#name : 'ValueHistoryPartTable',
	#superclass : 'Object',
	#instVars : [
		'keys',
		'values',
		'mask',
		'used',
		'version'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'accessing' }
ValueHistoryPartTable >> at: anObject [
	"The value, or nil"

	| theKeys theValues theMask i |
	theKeys := keys.
	theValues := values.
	theMask := mask.
	i := anObject valueHistoryHash bitAnd: theMask.
	[
	(theKeys at: i + 1) == anObject ifTrue: [ ^ theValues at: i + 1 ].
	(theValues at: i + 1) ifNil: [ ^ nil ].
	i := i + 1 bitAnd: theMask ] repeat
]

{ #category : 'accessing' }
ValueHistoryPartTable >> at: anObject put: aValue [

	| hash theKeys i |
	hash := anObject valueHistoryHash.
	[
	theKeys == keys ifFalse: [
		"At the start, and when another process rebuilt me at the last jump"
		theKeys := keys.
		i := hash bitAnd: mask ].
	(keys at: i + 1) == anObject ifTrue: [
		version := version + 1.
		^ values at: i + 1 put: aValue ].
	(values at: i + 1) ifNil: [
		keys at: i + 1 put: anObject.
		values at: i + 1 put: aValue.
		version := version + 1.
		used := used + 1.
		used * 2 > mask ifTrue: [ self rebuild ].
		^ aValue ].
	i := i + 1 bitAnd: mask ] repeat
]

{ #category : 'initialization' }
ValueHistoryPartTable >> initialize [

	super initialize.
	version := 0.
	used := 0.
	mask := 1023.
	keys := WeakArray new: 1024.
	values := Array new: 1024
]

{ #category : 'enumerating' }
ValueHistoryPartTable >> keysAndValuesDo: aBlock [

	| theKeys theValues |
	theKeys := keys.
	theValues := values.
	1 to: theKeys size do: [ :i |
		(theKeys at: i) ifNotNil: [ :key |
			aBlock value: key value: (theValues at: i) ] ]
]

{ #category : 'private' }
ValueHistoryPartTable >> rebuild [
	"Drop the keys that were collected, and make room for four times as many. Start again if another process changed me meanwhile. The loops send only primitives, because most of the cost of adding a key is here."

	| oldVersion live theKeys theValues newMask newKeys newValues key i |
	[
	oldVersion := version.
	theKeys := keys.
	theValues := values.
	live := 0.
	1 to: theKeys size do: [ :each |
		(theKeys at: each) ifNotNil: [ live := live + 1 ] ].
	newMask := 1024.
	[ newMask < (live * 8) ] whileTrue: [ newMask := newMask * 2 ].
	newKeys := WeakArray new: newMask.
	newValues := Array new: newMask.
	newMask := newMask - 1.
	live := 0.
	1 to: theKeys size do: [ :each |
		(key := theKeys at: each) ifNotNil: [
			i := key valueHistoryHash bitAnd: newMask.
			[ (newValues at: i + 1) isNil ] whileFalse: [
				i := i + 1 bitAnd: newMask ].
			newKeys at: i + 1 put: key.
			newValues at: i + 1 put: (theValues at: each).
			live := live + 1 ] ].
	version == oldVersion ifTrue: [
		keys := newKeys.
		values := newValues.
		mask := newMask.
		used := live.
		^ self ] ] repeat
]
