Extension { #name : 'ProtoObject' }

{ #category : '*Sindarin-ValueHistory' }
ProtoObject >> valueHistoryHash [
	"For hash tables whose size is a power of two. The hashes that the VM gives to objects created one after the other differ in few low bits, and #identityHash has none at all."

	| hash |
	hash := self basicIdentityHash.
	^ hash bitXor: (hash bitShift: -4)
]
