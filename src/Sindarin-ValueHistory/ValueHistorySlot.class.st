"
I am an instance variable that can record its own writes. Use me in a class definition:

	Object << #Account
		slots: { #balance => ValueHistorySlot };
		package: 'Bank'

I record only while a ValueHistoryRecorder that covers my class is recording. Otherwise I just store the value.

Every assignment to me is compiled to a check, the store, and a call to the log that is skipped when the check finds that nothing records. The check costs 2 to 3 ns on an Intel i7-4702MQ, also while nothing records. While recording, an assignment takes about 25 ns, as for an ordinary instance variable. Reads are compiled as for an ordinary instance variable.

Starting and stopping a recorder only sets one variable for each slot, whereas the MetaLinks for ordinary instance variables recompile every method that writes them. In return I need the class definition to be changed, and the methods that write me are larger. I also catch reflective writes with #write:to: (not #instVarAt:put:).
"
Class {
	#name : 'ValueHistorySlot',
	#superclass : 'IndexedSlot',
	#instVars : [
		'probe',
		'targetVariable'
	],
	#category : 'Sindarin-ValueHistory',
	#package : 'Sindarin-ValueHistory'
}

{ #category : 'attaching' }
ValueHistorySlot >> attach: aProbe [

	(probe notNil and: [ probe ~~ aProbe ]) ifTrue: [
		^ self error: 'Another recorder is already recording ' , name ].
	probe := aProbe.
	self targetVariable value: aProbe target
]

{ #category : 'attaching' }
ValueHistorySlot >> detach: aProbe [

	probe == aProbe ifFalse: [ ^ self ].
	self targetVariable value: nil.
	probe := nil
]

{ #category : 'code generation' }
ValueHistorySlot >> emitStore: aMethodBuilder [
	"Generate, with the new value on the stack:

		targetVariable value ifNotNil: [ :target |
			target add: self field: name old: <me> new: <stackTop> site: <this assignment> ].
		<me> := <stackTop>

	The variable is read only once, so another process can stop the recorder at any point. The temps are only used while recording: the value must be passed below other arguments, and no bytecode copies it from there."

	aMethodBuilder
		pushLiteralVariable: self targetVariable;
		pushDup;
		pushLiteral: nil;
		send: #==;
		jumpAheadTo: #notRecording if: true;
		addTemp: '0valueHistoryTarget';
		addTemp: '0valueHistoryNewValue';
		storeTemp: '0valueHistoryTarget';
		popTop;
		storeTemp: '0valueHistoryNewValue';
		pushTemp: '0valueHistoryTarget';
		pushReceiver;
		pushLiteral: name;
		pushInstVar: index;
		pushTemp: '0valueHistoryNewValue';
		pushLiteral: aMethodBuilder sourceNode asValueHistoryWriteSite;
		send: #add:field:old:new:site:;
		jumpAheadTarget: #notRecording;
		popTop;
		storeInstVar: index
]

{ #category : 'code generation' }
ValueHistorySlot >> emitValue: aMethodBuilder [

	aMethodBuilder pushInstVar: index
]

{ #category : 'copying' }
ValueHistorySlot >> postCopy [

	super postCopy.
	probe := nil.
	targetVariable := nil
]

{ #category : 'code generation' }
ValueHistorySlot >> targetVariable [
	"The methods that write me have this variable as a literal, so that they can test it without a send. Its value is what gets the writes, or nil while nothing records."

	^ targetVariable ifNil: [
		  targetVariable := LiteralVariable
			                    key: #ValueHistoryTarget
			                    value: nil ]
]

{ #category : 'meta-object-protocol' }
ValueHistorySlot >> write: aValue to: anObject [

	<reflection: 'Object Modification - State modification'>
	^ self write: aValue to: anObject site: nil
]

{ #category : 'meta-object-protocol' }
ValueHistorySlot >> write: aValue to: anObject site: aSite [
	"For reflective writes: an assignment does the same with inlined bytecodes. Methods compiled with my first version send this message, and keep working."

	self targetVariable value ifNotNil: [ :target |
		target
			add: anObject
			field: name
			old: (self read: anObject)
			new: aValue
			site: aSite ].
	^ super write: aValue to: anObject
]
