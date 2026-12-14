"
I test how SisSettings reads values from environment variables, caches them, and drops them when the default settings are reset.
"
Class {
	#name : 'SisSettingsTest',
	#superclass : 'TestCase',
	#instVars : [
		'settings'
	],
	#category : 'Sis-Tests',
	#package : 'Sis-Tests'
}

{ #category : 'running' }
SisSettingsTest >> setUp [
	super setUp.
	settings := SisSettingsForTest new
]

{ #category : 'tests' }
SisSettingsTest >> testAsDictionaryCachesEnvironmentValues [
	settings testEnvironment at: 'PHARO_SIS_PORT' put: '8087'.
	settings asDictionary.
	self assert: (settings settingsDict at: #port) equals: '8087'.
	self assert: (settings settingsDict includesKey: #screenshotDir)
]

{ #category : 'tests' }
SisSettingsTest >> testAsDictionaryIncludesEnvironmentValues [
	| dict |
	settings testEnvironment
		at: 'PHARO_SIS_PORT' put: '8087';
		at: 'PHARO_SIS_SCREENSHOT_DIR' put: '/tmp/shots'.
	settings at: #customKey put: 'customValue'.
	dict := settings asDictionary.
	self assert: (dict at: #port) equals: 8087.
	self assert: (dict at: #screenshotDir) equals: '/tmp/shots'.
	self assert: (dict at: #customKey) equals: 'customValue'.
	self assert: (dict at: #stackSize) equals: 100
]

{ #category : 'tests' }
SisSettingsTest >> testExplicitPortOverridesEnvironment [
	settings testEnvironment at: 'PHARO_SIS_PORT' put: '8087'.
	settings port: 9000.
	self assert: settings port equals: 9000.
	self assert: (settings settingsDict at: #port) equals: 9000
]

{ #category : 'tests' }
SisSettingsTest >> testExplicitPortSurvivesCopy [
	settings port: 9000.
	self assert: (SisSettings new initFrom: settings) port equals: 9000
]

{ #category : 'tests' }
SisSettingsTest >> testPortDefaultIsCached [
	self assert: settings port equals: 8086.
	self assert: (settings settingsDict at: #port) equals: 8086
]

{ #category : 'tests' }
SisSettingsTest >> testCachedPortIgnoresLaterEnvironmentChange [
	settings testEnvironment at: 'PHARO_SIS_PORT' put: '8096'.
	self assert: settings port equals: 8096.
	settings testEnvironment at: 'PHARO_SIS_PORT' put: '8087'.
	self assert: settings port equals: 8096
]

{ #category : 'tests' }
SisSettingsTest >> testPortFromEnvironmentIsCached [
	settings testEnvironment at: 'PHARO_SIS_PORT' put: '8087'.
	self assert: settings port equals: 8087.
	self assert: (settings settingsDict at: #port) equals: '8087'
]

{ #category : 'tests' }
SisSettingsTest >> testScreenshotDirFromEnvironmentIsCached [
	settings testEnvironment at: 'PHARO_SIS_SCREENSHOT_DIR' put: '/tmp/a'.
	self assert: settings screenshotDir equals: '/tmp/a'.
	settings testEnvironment at: 'PHARO_SIS_SCREENSHOT_DIR' put: '/tmp/b'.
	self assert: settings screenshotDir equals: '/tmp/a'.
	self assert: (settings settingsDict at: #screenshotDir) equals: '/tmp/a'
]

{ #category : 'tests' }
SisSettingsTest >> testAsDictionaryDoesNotCacheStackSizeDefault [
	self assert: (settings asDictionary at: #stackSize) equals: 100.
	self deny: (settings settingsDict includesKey: #stackSize)
]

{ #category : 'tests' }
SisSettingsTest >> testClassInitializeDropsCachedDefault [
	"Loading a new version re-runs SisSettings class >> initialize, which must drop
	values cached in a saved image (e.g. the snapshot build port)."
	| saved cached |
	saved := SisSettings instVarNamed: 'default'.
	[
		cached := SisSettings new.
		cached settingsDict: (IdentityDictionary with: #port -> 8096).
		SisSettings instVarNamed: 'default' put: cached.
		SisSettings initialize.
		self deny: (SisSettings default settingsDict includesKey: #port).
		self deny: SisSettings default identicalTo: cached ]
		ensure: [ SisSettings instVarNamed: 'default' put: saved ]
]

{ #category : 'tests' }
SisSettingsTest >> testExplicitStackSizeIsKept [
	settings stackSize: 200.
	self assert: settings stackSize equals: 200.
	self assert: (settings settingsDict at: #stackSize) equals: 200
]

{ #category : 'tests' }
SisSettingsTest >> testResetDefaultDropsExplicitPort [
	"Image startup calls SisSettings resetDefault, so a port set explicitly
	(e.g. the snapshot build port) does not survive an image save and restart."
	| saved explicit |
	saved := SisSettings instVarNamed: 'default'.
	[
		explicit := SisSettings new.
		explicit port: 8096.
		SisSettings instVarNamed: 'default' put: explicit.
		SisSettings resetDefault.
		self deny: SisSettings default identicalTo: explicit.
		self deny: (SisSettings default settingsDict includesKey: #port).
		self
			assert: SisSettings default port
			equals: (OSEnvironment current at: 'PHARO_SIS_PORT' ifAbsent: [ 8086 ]) asString asInteger ]
		ensure: [ SisSettings instVarNamed: 'default' put: saved ]
]
