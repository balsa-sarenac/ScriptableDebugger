"
I write an inherited variable and declare one of my own.
"
Class {
	#name : 'ValueHistoryTestSavings',
	#superclass : 'ValueHistoryTestAccount',
	#instVars : [
		'rate'
	],
	#category : 'Sindarin-ValueHistory-Tests',
	#package : 'Sindarin-ValueHistory-Tests'
}

{ #category : 'operations' }
ValueHistoryTestSavings >> addInterest [

	balance := balance + (balance * rate)
]

{ #category : 'accessing' }
ValueHistoryTestSavings >> rate: aNumber [

	rate := aNumber
]
