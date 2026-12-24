"
I test the recorder on ordinary instance variables, which it records with MetaLinks.
"
Class {
	#name : 'ValueHistoryRecorderTest',
	#superclass : 'TestCase',
	#instVars : [
		'recorder',
		'account'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'helpers' }
ValueHistoryRecorderTest >> accountClass [

	^ ValueHistoryTestAccount
]

{ #category : 'running' }
ValueHistoryRecorderTest >> setUp [

	super setUp.
	recorder := ValueHistoryRecorder new.
	account := self accountClass new
]

{ #category : 'running' }
ValueHistoryRecorderTest >> tearDown [

	recorder isRecording ifTrue: [ recorder stop ].
	super tearDown
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testAnswersWhenAndWhereTheValueChanged [

	| history change |
	recorder recordClass: self accountClass.
	recorder recordDuring: [
		account deposit: 100.
		account deposit: -30 ].
	history := recorder historyOf: account field: #balance.
	self assert: history isComplete.
	self
		assert: (history changes collect: [ :each | each newValue ])
		equals: #( 100 70 ).
	change := history lastChange.
	self assert: change oldValue equals: 100.
	self assert: change object identicalTo: account.
	self assert: change site methodClass equals: self accountClass.
	self assert: change site selector equals: #deposit:.
	self assert: change site line equals: 3.
	self
		assert: change site sourceCode
		equals: 'balance := balance + anInteger'
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testBoundedLogSaysThatWritesAreMissing [

	| history |
	recorder capacity: 4.
	recorder recordClass: self accountClass.
	recorder recordDuring: [
		1 to: 10 do: [ :each | account balance: each ] ].
	history := recorder historyOf: account field: #balance.
	self deny: history isComplete.
	self assert: recorder droppedCount equals: 6.
	self
		assert: (history writes collect: [ :each | each newValue ])
		equals: #( 7 8 9 10 ).
	self
		assert: (history writes collect: [ :each | each sequence ])
		equals: #( 7 8 9 10 )
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testChangesTo [

	recorder recordClass: self accountClass.
	recorder recordDuring: [
		#( 5 0 7 0 0 ) do: [ :each | account balance: each ] ].
	self
		assert: (((recorder historyOf: account field: #balance) changesTo: 0)
				 collect: [ :each | each sequence ])
		equals: #( 2 4 )
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testClearForgetsTheWrites [

	recorder recordClass: self accountClass.
	recorder recordDuring: [ account balance: 1 ].
	recorder clear.
	self assertEmpty: (recorder historyOf: account field: #balance) writes
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testDoesNotMixObjects [

	| other |
	other := self accountClass new.
	recorder recordClass: self accountClass.
	recorder recordDuring: [
		account balance: 1.
		other balance: 2 ].
	self
		assert: (recorder historyOf: other field: #balance) lastChange newValue
		equals: 2.
	self
		assert: (recorder historyOf: account field: #balance) writes size
		equals: 1
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testFieldsAreKeptApart [

	recorder recordClass: self accountClass.
	recorder recordDuring: [ account resetIn: #( 4 ) ].
	self
		assert: ((recorder historyOf: account) writes collect: [ :each |
				 each field -> each newValue ])
		equals: {
				(#owner -> 4).
				(#balance -> 4).
				(#balance -> 0) }
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testFirstSet [

	recorder recordClass: self accountClass.
	recorder recordDuring: [
		account := self accountClass new.
		account balance: 5 ].
	self
		assert:
		(recorder historyOf: account field: #balance) firstSet site selector
		equals: #initialize.
	self assert:
		(recorder historyOf: account field: #owner) firstSet isNil
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testFirstSetIsUnknownWhenSetBeforeTheRecording [

	recorder recordClass: self accountClass.
	recorder recordDuring: [
		account balance: nil.
		account balance: 5 ].
	self assert:
		(recorder historyOf: account field: #balance) firstSet isNil
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testHierarchyScopeAndClassRedefinition [

	| parent child object |
	parent := self class classInstaller make: [ :builder |
		          builder
			          name: #ValueHistoryTemporaryParent;
			          slots: #( a );
			          package: 'Sindarin-ValueHistory-Temporary' ].
	child := self class classInstaller make: [ :builder |
		         builder
			         name: #ValueHistoryTemporaryChild;
			         superclass: parent;
			         slots: #( b );
			         package: 'Sindarin-ValueHistory-Temporary' ].
	[
	child compile: 'a: x b: y a := x. b := y'.
	recorder recordHierarchyOf: parent.
	object := child new.
	recorder start.
	object perform: #a:b: with: 1 with: 2.
	self assert: (recorder historyOf: object) writes size equals: 2.
	self assert: (recorder historyOf: object) isComplete.
	child addInstVarNamed: 'c'.
	parent addInstVarNamed: 'd'.
	self deny: (recorder historyOf: object field: #b) isComplete ] ensure: [
		recorder isRecording ifTrue: [ recorder stop ].
		child removeFromSystem.
		parent removeFromSystem.
		self packageOrganizer removePackage:
			'Sindarin-ValueHistory-Temporary' ]
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testInitializationIsRecorded [

	| history |
	recorder recordClass: self accountClass.
	recorder recordDuring: [ account := self accountClass new ].
	history := recorder historyOf: account field: #balance.
	self assert: history lastChange oldValue isNil.
	self assert: history lastChange site selector equals: #initialize
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testInstrumentedCodeStillWorks [

	recorder recordClass: self accountClass.
	recorder recordDuring: [
		self assert: (account resetIn: #( 4 5 )) equals: 0.
		self assert: account owner equals: 5 ].
	self assert: account balance equals: 0
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testMethodAddedWhileRecordingIsRecorded [

	recorder recordClass: self accountClass.
	recorder start.
	[
	self accountClass
		compile: 'temporaryWrite balance := 42'
		classified: 'temporary'.
	account perform: #temporaryWrite ] ensure: [
		recorder stop.
		self accountClass removeSelector: #temporaryWrite ].
	self
		assert:
		(recorder historyOf: account field: #balance) lastChange newValue
		equals: 42
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testPackageScope [

	recorder recordPackage: 'Sindarin-ValueHistory-Tests'.
	account := ValueHistoryTestSavings new.
	recorder recordDuring: [ account rate: 2 ].
	self
		assert: (recorder historyOf: account field: #rate) lastChange newValue
		equals: 2
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testPrinting [

	| text |
	recorder recordClass: self accountClass.
	recorder recordDuring: [ account deposit: 100 ].
	text := (recorder historyOf: account field: #balance) printString.
	self assert: (text includesSubstring: '#1 balance: 0 -> 100 in ').
	self assert: (text includesSubstring:
			 '>>#deposit: line 3: balance := balance + anInteger')
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testRecordDuringAnswersTheBlockValueAndStopsOnError [

	recorder recordClass: self accountClass.
	self assert: (recorder recordDuring: [ 3 ]) equals: 3.
	self
		should: [ recorder recordDuring: [ ZeroDivide signal ] ]
		raise: ZeroDivide.
	self deny: recorder isRecording
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testRefusesToRecordItself [

	self
		should: [ recorder recordClass: ValueHistoryLog ]
		raise: Error
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testRestartKeepsEarlierWrites [

	recorder recordClass: self accountClass.
	recorder recordDuring: [ account balance: 1 ].
	account balance: 2.
	recorder recordDuring: [ account balance: 3 ].
	self
		assert:
			((recorder historyOf: account field: #balance) writes collect: [
				 :each | each newValue ])
		equals: #( 1 3 )
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testSameValueIsAWriteButNotAChange [

	| history |
	recorder recordClass: self accountClass.
	recorder recordDuring: [ account balance: 0 ].
	history := recorder historyOf: account field: #balance.
	self assert: history writes size equals: 1.
	self assertEmpty: history changes.
	self assert: history lastChange isNil
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testStopRemovesTheInstrumentation [

	recorder recordClass: self accountClass.
	recorder recordDuring: [ account balance: 1 ].
	account balance: 2.
	self
		assert: (recorder historyOf: account field: #balance) writes size
		equals: 1.
	self assertEmpty: ((self accountClass >> #balance:) ast
			 allChildren select: [ :each | each hasMetaLinks ])
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testSubclassWritesToInheritedVariable [

	account := ValueHistoryTestSavings new.
	account
		balance: 10;
		rate: 1.
	recorder recordClass: ValueHistoryTestAccount.
	recorder recordDuring: [ account addInterest ].
	self
		assert:
			(recorder historyOf: account field: #balance) lastChange site
				methodClass
		equals: ValueHistoryTestSavings
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testUnrecordedFieldFails [

	account := ValueHistoryTestSavings new.
	recorder recordClass: ValueHistoryTestAccount.
	recorder recordDuring: [ account rate: 2 ].
	self should: [ recorder historyOf: account field: #rate ] raise: Error.
	self should: [ recorder historyOf: 3 field: #balance ] raise: Error
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testValueAfter [

	| history |
	recorder recordClass: self accountClass.
	account balance: 9.
	recorder recordDuring: [
		self accountClass new.
		account balance: 1.
		account balance: 2 ].
	history := recorder historyOf: account field: #balance.
	self assert: (history valueAfter: 1) equals: 9.
	self assert: (history valueAfter: 2) equals: 1.
	self assert: (history valueAfter: 99) equals: 2
]

{ #category : 'tests' }
ValueHistoryRecorderTest >> testWritesFromTwoProcesses [

	| done |
	done := Semaphore new.
	recorder recordClass: self accountClass.
	recorder recordDuring: [
		2 timesRepeat: [
			[
			1 to: 1000 do: [ :each |
				account balance: each.
				each \\ 50 = 0 ifTrue: [ Processor yield ] ].
			done signal ] forkAt: Processor userBackgroundPriority ].
		done
			wait;
			wait ].
	self
		assert: (recorder historyOf: account field: #balance) writes size
		equals: 2000
]
