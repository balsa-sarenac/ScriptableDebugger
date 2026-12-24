"
I load the value history recorder.

I am separate from BaselineOfSindarin because the Pharo image already ships Sindarin: loading a new group of that baseline makes Metacello compare it with the shipped version.
"
Class {
	#name : 'BaselineOfSindarinValueHistory',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfSindarinValueHistory',
	#package : 'BaselineOfSindarinValueHistory'
}

{ #category : 'baselines' }
BaselineOfSindarinValueHistory >> baseline: spec [

	<baseline>
	spec for: #common do: [
		spec
			package: 'Sindarin-ValueHistory';
			package: 'Sindarin-ValueHistory-Tests'
			with: [ spec requires: #( 'Sindarin-ValueHistory' ) ] ]
]
