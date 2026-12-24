Class {
	#name : 'BaselineOfSindarin',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfSindarin',
	#package : 'BaselineOfSindarin'
}

{ #category : 'baselines' }
BaselineOfSindarin >> baseline: spec [

	<baseline>
	spec for: #common do: [
		spec
			package: 'Sindarin';
			package: 'Sindarin-Tests';
			package: 'Sindarin-Experiments';
			package: 'Sindarin-ValueHistory';
			package: 'Sindarin-ValueHistory-Tests'
			with: [ spec requires: #( 'Sindarin-ValueHistory' ) ] ].

	spec
		group: 'default' with: #( 'Sindarin' 'Sindarin-Tests' );
		group: 'experiments' with: #( 'default' 'Sindarin-Experiments' );
		group: 'valueHistory' with: #( 'Sindarin-ValueHistory' 'Sindarin-ValueHistory-Tests' )
]
