Class {
	#name : 'SisSettings',
	#superclass : 'Object',
	#instVars : [
		'settingsDict'
	],
	#classInstVars : [
		'default'
	],
	#category : 'Sis-Core',
	#package : 'Sis-Core'
}

{ #category : 'instance creation' }
SisSettings class >> default [
	^ default ifNil: [ default := self new ]
]

{ #category : 'instance creation' }
SisSettings class >> defaultCopied [
	^ self new initFrom: self default
]

{ #category : 'class initialization' }
SisSettings class >> initialize [
	"Discard the default settings so that values kept in an existing image
	(e.g. #port in a saved image) are dropped on load."
	super initialize.
	self resetDefault
]

{ #category : 'class initialization' }
SisSettings class >> resetDefault [
	"Discard the default settings. Called on image startup (see SisServer class >> startUp:),
	so explicitly set values last only while the image runs, and values are re-read
	from environment variables or defaults after a restart."
	default := nil
]

{ #category : 'actions-dictionary' }
SisSettings >> at: key [
	^ self settingsDict at: key
]

{ #category : 'actions-dictionary' }
SisSettings >> at: key ifAbsent: aBlock [
	^ self settingsDict at: key ifAbsent: aBlock
]

{ #category : 'actions-dictionary' }
SisSettings >> at: key fallback: anArray type: aClass [
	| rawValue |
	rawValue := self at: key fallback: anArray.
	^ rawValue ifNotNil: [ aClass readFrom: rawValue asString ]
]

{ #category : 'actions-dictionary' }
SisSettings >> at: key fallback: anArray [
	"Answer the explicitly set value, or else the environment variable or default value.
	The fallback value is cached, so the environment is read only once per settings instance.
	The cache does not survive an image restart, because SisSettings resetDefault is called on startup."
	^ self at: key ifAbsentPut: [
		self envAt: anArray first ifAbsent: [ anArray last ] ]
]

{ #category : 'actions-dictionary' }
SisSettings >> at: key ifAbsentPut: aBlock [
	^ self settingsDict at: key ifAbsentPut: aBlock
]

{ #category : 'actions-dictionary' }
SisSettings >> at: key put: value [
	^ self settingsDict at: key put: value
]

{ #category : 'actions-dictionary' }
SisSettings >> keys [
	^ self settingsDict keys
]

{ #category : 'accessing' }
SisSettings >> defaultOutput [
	^ self at: #defaultOutput ifAbsentPut: [ #json ]
]

{ #category : 'accessing' }
SisSettings >> defaultOutput: aSymbol [
	self at: #defaultOutput put: aSymbol
]

{ #category : 'initialization' }
SisSettings >> initialize [
	settingsDict := nil
]

{ #category : 'initialization' }
SisSettings >> initFrom: otherSettings [
	self initialize.
	otherSettings settingsDict keysAndValuesDo: [ :k :v |
		self settingsDict at: k put: v ]
]

{ #category : 'accessing' }
SisSettings >> port [
	^ self at: #port fallback: {'PHARO_SIS_PORT'. 8086} type: Integer
]

{ #category : 'accessing' }
SisSettings >> port: aNumber [
	self at: #port put: aNumber
]

{ #category : 'accessing-private' }
SisSettings >> settingsDict [
	^ settingsDict ifNil: [ settingsDict := IdentityDictionary new ]
]

{ #category : 'accessing-private' }
SisSettings >> settingsDict: anObject [
	settingsDict := anObject
]

{ #category : 'accessing' }
SisSettings >> screenshotDir [
	^ self at: #screenshotDir fallback: {'PHARO_SIS_SCREENSHOT_DIR'. FileLocator temp fullName}
]

{ #category : 'accessing' }
SisSettings >> screenshotDir: aString [
	self at: #screenshotDir put: aString
]

{ #category : 'accessing' }
SisSettings >> screenshotDirectory [
	^ self screenshotDir asFileReference
]

{ #category : 'accessing' }
SisSettings >> stackSize [
	^ self at: #stackSize ifAbsent: [ 100 ]
]

{ #category : 'accessing' }
SisSettings >> stackSize: aNumber [
	self at: #stackSize put: aNumber
]

{ #category : 'accessing-keys' }
SisSettings >> teapotConfigKeys [
	^ #(#defaultOutput #port)
]

{ #category : 'accessing-keys' }
SisSettings >> definedSettingsKeys [
	^ #(#port #screenshotDir #stackSize)
]

{ #category : 'converting' }
SisSettings >> teapotConfig [
	^ self teapotConfigKeys inject: Dictionary new into: [ :dict :key |
		dict at: key put: (self perform: key);
		yourself ]
]

{ #category : 'converting' }
SisSettings >> asDictionary [
	"Answer the stored values plus the current values of the defined keys."
	| dict |
	dict := Dictionary new.
	self keys do: [ :each | dict at: each put: (self at: each) ].
	self definedSettingsKeys do: [ :each | dict at: each put: (self perform: each) ].
	^ dict
]

{ #category : 'private' }
SisSettings >> envAt: key ifAbsent: aBlock [
    ^ OSEnvironment current at: key ifAbsent: aBlock
]
