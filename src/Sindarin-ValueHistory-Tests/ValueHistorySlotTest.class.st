"
I run the same tests on a class whose balance is a ValueHistorySlot.
"
Class {
	#name : 'ValueHistorySlotTest',
	#superclass : 'ValueHistoryRecorderTest',
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'testing' }
ValueHistorySlotTest class >> shouldInheritSelectors [

	^ true
]

{ #category : 'helpers' }
ValueHistorySlotTest >> accountClass [

	^ ValueHistoryTestSlotAccount
]

{ #category : 'tests' }
ValueHistorySlotTest >> testReflectiveWriteIsRecordedWithoutASite [

	| change |
	recorder recordClass: self accountClass.
	recorder recordDuring: [
		(self accountClass slotNamed: #balance) write: 8 to: account ].
	change := (recorder historyOf: account field: #balance) lastChange.
	self assert: change newValue equals: 8.
	self assert: change site isNil.
	self assert: (change printString includesSubstring: 'unknown code')
]

{ #category : 'tests' }
ValueHistorySlotTest >> testTwoRecordersOnOneSlotAreRefused [

	| second |
	recorder recordClass: self accountClass.
	recorder start.
	second := ValueHistoryRecorder new.
	second recordClass: self accountClass.
	self should: [ second start ] raise: Error.
	self deny: second isRecording.
	account balance: 1.
	self
		assert: (recorder historyOf: account field: #balance) writes size
		equals: 1
]
