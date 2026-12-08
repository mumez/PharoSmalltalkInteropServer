"
I am a SisSettings whose environment variables come from a dictionary instead of the OS, so tests can change them freely.

Responsibility:
- Answer environment variable lookups from my testEnvironment dictionary.

Collaborators:
- SisSettingsTest uses me to check how SisSettings reads environment variables.
"
Class {
	#name : 'SisSettingsForTest',
	#superclass : 'SisSettings',
	#instVars : [
		'testEnvironment'
	],
	#category : 'Sis-Tests',
	#package : 'Sis-Tests'
}

{ #category : 'private' }
SisSettingsForTest >> envAt: key ifAbsent: aBlock [
	^ self testEnvironment at: key ifAbsent: aBlock
]

{ #category : 'accessing' }
SisSettingsForTest >> testEnvironment [
	^ testEnvironment ifNil: [ testEnvironment := Dictionary new ]
]
