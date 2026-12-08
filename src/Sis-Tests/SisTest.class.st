Class {
	#name : 'SisTest',
	#superclass : 'TestCase',
	#category : 'Sis-Tests',
	#package : 'Sis-Tests'
}

{ #category : 'tests-settings' }
SisTest >> testSettingsFallbackEnvVarFound [
	| settings result |
	settings := SisSettings new.
	result := settings at: #testPath fallback: {'PATH'. ''}.
	self assert: result equals: (OSEnvironment current at: 'PATH' ifAbsent: [''])
]

{ #category : 'tests-settings' }
SisTest >> testSettingsFallbackEnvVarAbsent [
	| settings result |
	settings := SisSettings new.
	result := settings at: #testPort fallback: {'PHARO_SIS_NONEXISTENT_XYZ'. 9999} type: Integer.
	self assert: result equals: 9999
]

{ #category : 'tests-printing' }
SisTest >> testIsRunningWithoutTeapot [
	self deny: SisServer new isRunning
]

{ #category : 'tests-printing' }
SisTest >> testStatusStringWhenNotRunning [
	| server status |
	server := SisServer new.
	server settings: (SisSettings new
			 at: #port put: 8086;
			 yourself).
	status := server statusString.
	self assert: (status beginsWith: 'isRunning=false, settings={').
	self assert: (status includesSubstring: '#port->8086').
	self assert: (status includesSubstring: '#stackSize->100')
]

{ #category : 'tests-printing' }
SisTest >> testStatusStringIncludesPortFromEnvironment [
	| server settings |
	settings := SisSettingsForTest new.
	settings testEnvironment at: 'PHARO_SIS_PORT' put: '8087'.
	server := SisServer new.
	server settings: settings.
	self assert: (server statusString includesSubstring: '#port->8087')
]

{ #category : 'tests-printing' }
SisTest >> testStatusStringWhenRunning [
	self assert: (SisServer current statusString beginsWith: 'isRunning=true, settings={')
]

{ #category : 'tests-printing' }
SisTest >> testPrintOn [
	| server |
	server := SisServer new.
	server settings: (SisSettings new
			 at: #port put: 8086;
			 yourself).
	self assert: (server printString beginsWith: 'a SisServer(isRunning=false, settings={').
	self assert: (server printString includesSubstring: '#port->8086').
	self assert: (server printString endsWith: '})')
]

{ #category : 'private' }
SisTest >> baseUrl [
	| port |
	port := SisServer current teapotConfig at: #port ifAbsent: [8086].
	^ ('http://localhost:{1}' format: { port } ) asUrl.
]

{ #category : 'private' }
SisTest >> get: anUrl [
	| resp |
	resp := ZnEasy get: anUrl.
	^ NeoJSONReader fromString:  resp  contents
]

{ #category : 'private' }
SisTest >> post: anUrl dictionary:  dict [
	| json resp |
	json := NeoJSONWriter  toString: dict.
	resp := ZnEasy post: anUrl data:  (ZnEntity json: json).
	^ NeoJSONReader fromString:  resp  contents
]

{ #category : 'private' }
SisTest >> createTemporaryForceTestProject [
	"Create a tiny Metacello project outside Sis baselines for install-project force tests."
	| tempDir |
	tempDir := FileSystem workingDirectory / 'temp_sis_force_test'.
	tempDir ensureDeleteAll.
	tempDir ensureCreateDirectory.
	self writeTemporaryForceTestBaselineTo: tempDir.
	self writeTemporaryForceTestCoreTo: tempDir.
	^ tempDir
]

{ #category : 'private' }
SisTest >> installTemporaryForceTestProjectAt: tempDir force: forceBoolean [
	| url |
	url := self baseUrl / 'install-project'.
	url queryAt: 'project_name' put: 'SisForceTest'.
	url queryAt: 'repository_url' put: 'tonel://' , tempDir absolutePath pathString.
	forceBoolean ifTrue: [ url queryAt: 'force' put: 'true' ].
	^ self get: url
]

{ #category : 'private' }
SisTest >> removeTemporaryForceTestProject: tempDir [
	(self packageOrganizer packageNamed: 'SisForceTest-Core' ifAbsent: [ nil ])
		ifNotNil: [ :pkg | pkg removeFromSystem ].
	(self packageOrganizer packageNamed: 'BaselineOfSisForceTest' ifAbsent: [ nil ])
		ifNotNil: [ :pkg | pkg removeFromSystem ].
	(MetacelloProjectRegistration
		registrationForClassNamed: 'BaselineOfSisForceTest'
		ifAbsent: [ nil ]) ifNotNil: [ :reg | reg unregisterProject ].
	tempDir exists ifTrue: [ tempDir deleteAll ]
]

{ #category : 'private' }
SisTest >> writeTemporaryForceTestBaselineTo: tempDir [
	| dir |
	dir := (tempDir / 'BaselineOfSisForceTest') ensureCreateDirectory.
	(dir / 'package.st') writeStreamEncoded: 'utf8' do: [ :s |
			s nextPutAll: 'Package {
	#name : ''BaselineOfSisForceTest''
}
' ].
	(dir / 'BaselineOfSisForceTest.class.st') writeStreamEncoded: 'utf8' do: [ :s |
			s nextPutAll: 'Class {
	#name : ''BaselineOfSisForceTest'',
	#superclass : ''BaselineOf'',
	#category : ''BaselineOfSisForceTest'',
	#package : ''BaselineOfSisForceTest''
}

{ #category : ''baselines'' }
BaselineOfSisForceTest >> baseline: spec [
	<baseline>
	spec for: #common do: [ spec package: ''SisForceTest-Core'' ]
]
' ]
]

{ #category : 'private' }
SisTest >> writeTemporaryForceTestCoreTo: tempDir [
	| dir |
	dir := (tempDir / 'SisForceTest-Core') ensureCreateDirectory.
	(dir / 'package.st') writeStreamEncoded: 'utf8' do: [ :s |
			s nextPutAll: 'Package {
	#name : ''SisForceTest-Core''
}
' ].
	(dir / 'SisForceTestDummy.class.st') writeStreamEncoded: 'utf8' do: [ :s |
			s nextPutAll: 'Class {
	#name : ''SisForceTestDummy'',
	#superclass : ''Object'',
	#category : ''SisForceTest-Core'',
	#package : ''SisForceTest-Core''
}

{ #category : ''accessing'' }
SisForceTestDummy >> value [
	^ 42
]
' ]
]

{ #category : 'tests' }
SisTest >> testEval [
	| url postData resp result |
	url := self baseUrl / 'eval'.
	postData := { ('code' -> '5 rem: 3') } asDictionary.
	resp := self post: url dictionary: postData.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: result  equals:  2
]

{ #category : 'tests' }
SisTest >> testEvalWithUnserializableResult [
	| url postData resp errorInfo description |
	url := self baseUrl / 'eval'.
	postData := { ('code' -> 'Object new') } asDictionary.
	resp := self post: url dictionary: postData.
	self assert: (resp at: #success).
	errorInfo := resp at: #error.
	description := errorInfo at: #description.
	self assert: (description includesSubstring: 'Result is a').
	self assert: (description includesSubstring: 'cannot be serialized as JSON').
	self assert: (errorInfo includesKey: #suggestion)
]

{ #category : 'tests' }
SisTest >> testEvalWithError [
	| url postData resp errorInfo receiver stackTrace |
	url := self baseUrl / 'eval'.
	postData := { ('code' -> '1 / 0') } asDictionary.
	resp := self post: url dictionary: postData.
	self deny: (resp at: #success).
	errorInfo := resp at: #error.
	self assert: (errorInfo at: #description) equals: 'ZeroDivide'.
	self assert: (errorInfo includesKey: #stack_trace).
	stackTrace := errorInfo at: #stack_trace.
	self assert: (stackTrace includesSubstring: 'SmallInteger>>/').
	receiver := errorInfo at: #receiver.
	self assert: (receiver at: #class) equals: 'SmallInteger'.
	self assert: (receiver at: #self) equals: '1'
]

{ #category : 'tests' }
SisTest >> testExportImportPackage [
	| url resp result tempDir |
	tempDir := FileSystem workingDirectory / 'temp_export'.
	tempDir ensureCreateDirectory.
	url := self baseUrl / 'export-package'.
	url queryAt: 'package_name' put: 'Sis-DummyTests'.
	url queryAt: 'path' put: tempDir absolutePath pathString.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result beginsWith: 'Sis-DummyTests exported to: ').

	url := self baseUrl / 'import-package'.
	url queryAt: 'package_name' put: 'Sis-DummyTests'.
	url queryAt: 'path' put: tempDir absolutePath pathString.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result beginsWith: 'Sis-DummyTests imported from: ').

	tempDir deleteAll
]

{ #category : 'tests' }
SisTest >> testGetClassComment [
	| url resp result |
	url := self baseUrl / 'get-class-comment'.
	url queryAt: 'class_name' put: 'SisFixtureClassForTest'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: result equals: 'SisFixtureClassForTest is a fixture class for SIS testing'
]

{ #category : 'tests' }
SisTest >> testGetClassSource [
	| url resp result |
	url := self baseUrl / 'get-class-source'.
	url queryAt: 'class_name' put: 'SisFixtureClassForTest'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'SisFixtureClassForTest').
	self assert: (result includesSubstring: 'testMethodAaa').
	self assert: (result includesSubstring: 'instVarA')
]

{ #category : 'tests' }
SisTest >> testGetMethodSource [
	"Test getting an instance method source"
	| url resp result |
	url := self baseUrl / 'get-method-source'.
	url queryAt: 'class_name' put: 'SisFixtureClassForTest'.
	url queryAt: 'method_name' put: 'testMethodBbb'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'testMethodBbb').
	self assert: (result includesSubstring: 'TestSymbolBBB')
]

{ #category : 'tests' }
SisTest >> testGetMethodSourceClassMethodOldWay [
	"Test getting a class method using the old 'ClassName class' syntax"
	| url resp result |
	url := self baseUrl / 'get-method-source'.
	url queryAt: 'class_name' put: 'SisFixtureClassForTest class'.
	url queryAt: 'method_name' put: 'testClassMethodCcc'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'testClassMethodCcc').
	self assert: (result includesSubstring: 'TestClassMethodCCC')
]

{ #category : 'tests' }
SisTest >> testGetMethodSourceClassMethodWithFlag [
	"Test getting a class method using the is_class_method parameter"
	| url resp result |
	url := self baseUrl / 'get-method-source'.
	url queryAt: 'class_name' put: 'SisFixtureClassForTest'.
	url queryAt: 'method_name' put: 'testClassMethodCcc'.
	url queryAt: 'is_class_method' put: true.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'testClassMethodCcc').
	self assert: (result includesSubstring: 'TestClassMethodCCC')
]

{ #category : 'tests' }
SisTest >> testGetMethodSourceClassMethodWithFalseFlag [
	"Test that is_class_method=false returns instance method"
	| url resp result |
	url := self baseUrl / 'get-method-source'.
	url queryAt: 'class_name' put: 'SisFixtureClassForTest'.
	url queryAt: 'method_name' put: 'testMethodBbb'.
	url queryAt: 'is_class_method' put: false.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'testMethodBbb').
	self assert: (result includesSubstring: 'TestSymbolBBB')
]

{ #category : 'tests' }
SisTest >> testInstallProject [
	| url resp result errorDesc |
	url := self baseUrl / 'install-project'.
	url queryAt: 'project_name' put: 'PharoSmalltalkInteropServer'.
	url queryAt: 'repository_url' put: 'github://mumez/PharoSmalltalkInteropServer:main/src'.
	url queryAt: 'load_groups' put: 'NonExistentGroupA, NonExistentGroupB'.
	resp := self get: url.
	self deny: (resp at: #success).
	result := resp at: #error.
	errorDesc := result at: #description.
	self assert: ((errorDesc beginsWith: 'Error: Name not found') or: [errorDesc beginsWith: 'MetacelloConflictingProjectError:']). "for CI"

]

{ #category : 'tests' }
SisTest >> testInstallProjectWithForce [
	"Isolated temp project (outside Sis baselines): dirty package raises MCMergeOrLoadWarning,
	and force=true loads through it instead of returning an error."
	| tempDir resp workingCopy |
	tempDir := self createTemporaryForceTestProject.
	[
		resp := self installTemporaryForceTestProjectAt: tempDir force: false.
		self assert: (resp at: #success).
		workingCopy := (MCPackage named: 'SisForceTest-Core') workingCopy.
		workingCopy modified: true.
		resp := self installTemporaryForceTestProjectAt: tempDir force: true.
		self assert: (resp at: #success).
		self assert: ((resp at: #result) beginsWith: 'Installed:')
	] ensure: [ self removeTemporaryForceTestProject: tempDir ]
]

{ #category : 'tests' }
SisTest >> testListClasses [
	| url resp result |
	url := self baseUrl / 'list-classes'.
	url queryAt: 'package_name' put: 'Sis-Tests'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includes: 'SisTest').
	self assert: (result includes: 'SisFixtureClassForTest')
]

{ #category : 'tests' }
SisTest >> testListExtendedClasses [
	| url resp result |
	url := self baseUrl / 'list-extended-classes'.
	url queryAt: 'package_name' put: 'System-Object Events'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includes: 'Object')
]

{ #category : 'tests' }
SisTest >> testListMethods [
	| url resp result |
	url := self baseUrl / 'list-methods'.
	url queryAt: 'package_name' put: 'Sis-Tests'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includes: 'SisTest>>#testEval').
	self assert: (result includes: 'SisFixtureClassForTest>>#testMethodBbb')
]

{ #category : 'tests' }
SisTest >> testListPackages [
	| url resp result |
	url := self baseUrl / 'list-packages'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includes: 'Sis-Core').
	self assert: (result includes: 'Sis-Tests')
]

{ #category : 'tests' }
SisTest >> testRunClassTest [
	| url resp result |
	url := self baseUrl / 'run-class-test'.
	url queryAt: 'class_name' put: 'SisDummyTest'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: '2 ran, 2 passed, ')
]

{ #category : 'tests' }
SisTest >> testRunPackageTest [
	| url resp result |
	url := self baseUrl / 'run-package-test'.
	url queryAt: 'package_name' put: 'Sis-DummyTests'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: '3 ran, 3 passed, ')
]

{ #category : 'tests-subscription' }
SisTest >> testRequestAnnouncementDeliveredToSubscriber [
	| server announcements url resp requestAnnouncements |
	server := SisServer current.
	announcements := OrderedCollection new.

	[
		server
			subscribeOnRequest: [ :announcement | announcements add: announcement ]
			for: self.

		url := self baseUrl / 'list-packages'.
		resp := self get: url.
		self assert: (resp at: #success).

		requestAnnouncements := announcements select: [ :each |
			(each teapotRequest url asString includesSubstring: '/list-packages') ].

		self assert: requestAnnouncements size equals: 2.
		self assert: requestAnnouncements first class equals: SisRequestAnnouncement.
		self assert: requestAnnouncements first type equals: #before.
		self assert: requestAnnouncements second type equals: #after
	] ensure: [ server unsubscribe: self ]
]

{ #category : 'tests' }
SisTest >> testReadScreenDefault [
	| url resp result structure summary |
	url := self baseUrl / 'read-screen'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.

	"Verify structure was extracted"
	structure := result at: #structure.
	self assert: (structure includesKey: #morphs).
	self assert: (structure includesKey: #totalMorphs).
	self assert: (structure at: #totalMorphs) > 0.

	"Verify summary was built"
	summary := result at: #summary.
	self assert: (summary includesSubstring: 'World with').

	"Verify target type was returned"
	self assert: (result at: #target_type) equals: 'world'
]

{ #category : 'tests' }
SisTest >> testReadScreenNoScreenshot [
	| url resp result structure |
	url := self baseUrl / 'read-screen'.
	url queryAt: 'capture_screenshot' put: 'false'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.

	"Verify no screenshot file was created"
	self deny: (result includesKey: #screenshot).

	"Verify structure was still extracted"
	structure := result at: #structure.
	self assert: (structure includesKey: #morphs)
]

{ #category : 'tests' }
SisTest >> testReadScreenResponseStructure [
	| url resp result |
	url := self baseUrl / 'read-screen'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.

	"Verify required response fields"
	self assert: (result includesKey: #target_type).
	self assert: (result includesKey: #structure).
	self assert: (result includesKey: #summary).

	"Verify structure is a dictionary"
	self assert: ((result at: #structure) isKindOf: Dictionary).

	"Verify summary is a string"
	self assert: ((result at: #summary) isKindOf: String)
]

{ #category : 'tests' }
SisTest >> testReadScreenRoassal [
	| url resp result structure summary canvases |
	url := self baseUrl / 'read-screen'.
	url queryAt: 'target_type' put: 'roassal'.
	url queryAt: 'capture_screenshot' put: 'false'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.

	"Verify target type is returned"
	self assert: (result at: #target_type) equals: 'roassal'.

	"Verify structure has required keys"
	structure := result at: #structure.
	self assert: (structure includesKey: #canvases).
	self assert: (structure includesKey: #canvasCount).

	"Verify canvases is an array"
	canvases := structure at: #canvases.
	self assert: (canvases isKindOf: Array).

	"Verify each canvas has expected properties"
	canvases do: [ :canvas |
		self assert: (canvas includesKey: #class).
		self assert: (canvas includesKey: #bounds).
		self assert: (canvas includesKey: #visible).
		self assert: (canvas includesKey: #canvasClass).
		"Node/edge counts may not be present if canvas is empty"
		(canvas includesKey: #nodeCount) ifTrue: [
			self assert: ((canvas at: #nodeCount) >= 0) ].
		(canvas includesKey: #edgeCount) ifTrue: [
			self assert: ((canvas at: #edgeCount) >= 0) ].
		(canvas includesKey: #shapeCount) ifTrue: [
			self assert: ((canvas at: #shapeCount) >= 0) ].
	].

	"Verify summary mentions roassal"
	summary := result at: #summary.
	self assert: (summary includesSubstring: 'Roassal')
]

{ #category : 'tests' }
SisTest >> testReadScreenSpec [
	| url resp result structure summary presenters |
	url := self baseUrl / 'read-screen'.
	url queryAt: 'target_type' put: 'spec'.
	url queryAt: 'capture_screenshot' put: 'false'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.

	"Verify target type is returned"
	self assert: (result at: #target_type) equals: 'spec'.

	"Verify structure has presenters key and windowCount"
	structure := result at: #structure.
	self assert: (structure includesKey: #presenters).
	self assert: (structure includesKey: #windowCount).
	presenters := structure at: #presenters.
	self assert: (presenters isKindOf: Array).

	"Verify each presenter has expected properties"
	presenters do: [ :presenter |
		self assert: (presenter includesKey: #class).
		self assert: (presenter includesKey: #title).
		self assert: (presenter includesKey: #hasMenu).
		self assert: (presenter includesKey: #presenter).
	].

	"Verify summary mentions spec"
	summary := result at: #summary.
	self assert: (summary includesSubstring: 'Spec')
]

{ #category : 'tests' }
SisTest >> testSearchClassesLike [
	| url resp result |
	url := self baseUrl / 'search-classes-like'.
	url queryAt: 'class_name_query' put: 'SisFixture'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includes: 'SisFixtureClassForTest')
]

{ #category : 'tests' }
SisTest >> testSearchImplementors [
	| url resp result |
	url := self baseUrl / 'search-implementors'.
	url queryAt: 'method_name' put: 'testMethodAaa'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result isKindOf: Array).
	self assert: result size equals: 1 .
	self assert: (result first at: 'class') equals: 'SisFixtureClassForTest'.
	self assert: (result first at: 'method') equals: 'testMethodAaa'
]

{ #category : 'tests' }
SisTest >> testSearchMethodLike [
	| url resp result |
	url := self baseUrl / 'search-methods-like'.
	url queryAt: 'method_name_query' put: 'testMethodAa'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assertCollection: result sorted equals: #('testMethodAaa' 'testMethodAab')
]

{ #category : 'tests' }
SisTest >> testSearchReferences [
	| url resp result |
	url := self baseUrl / 'search-references'.
	url queryAt: 'program_symbol' put: 'TestSymbolBBB'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result isKindOf: Array).
	self assert: result size equals: 1.
	self assert: (result first at: 'class') equals: 'SisFixtureClassForTest'.
	self assert: (result first at: 'method') equals: 'testMethodBbb'
]

{ #category : 'tests' }
SisTest >> testSearchReferencesToClass [
	| url resp result |
	url := self baseUrl / 'search-references-to-class'.
	url queryAt: 'class_name' put: 'SisTest'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: result size equals: 1.
	self assert: (result first at: 'package') equals: 'Sis-Tests'.
	self assert: (result first at: 'class') equals: 'SisFixtureClassForTest'.
	self assert: (result first at: 'method') equals: 'testMethodAaa'
]

{ #category : 'tests' }
SisTest >> testSearchTraitsLike [
	| url resp result |
	url := self baseUrl / 'search-traits-like'.
	url queryAt: 'trait_name_query' put: 'SisFixtureTrait'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assertCollection: result  equals: #('SisFixtureTraitForTest')
]

{ #category : 'tests' }
SisTest >> testApplySettings [
	| url postData resp result getUrl getResp getResult |
	url := self baseUrl / 'apply-settings'.
	postData := { ('settings' -> { ('stackSize' -> 200). ('customKey' -> 'customValue') } asDictionary) } asDictionary.
	resp := self post: url dictionary: postData.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'Settings applied successfully').

	"Verify settings were actually applied"
	getUrl := self baseUrl / 'get-settings'.
	getResp := self get: getUrl.
	self assert: (getResp at: #success).
	getResult := getResp at: #result.
	self assert: (getResult at: #stackSize) equals: 200.
	self assert: (getResult at: #customKey) equals: 'customValue'
]

{ #category : 'tests' }
SisTest >> testGetSettingsWithUnserializableValue [
	| url resp errorInfo |
	SisServer current settings at: #testUnserializable put: Object new.
	[
		url := self baseUrl / 'get-settings'.
		resp := self get: url.
		self deny: (resp at: #success).
		errorInfo := resp at: #error.
		self assert: ((errorInfo at: #description) includesSubstring: 'JSON mapping not found')
	] ensure: [
		SisServer current settings settingsDict removeKey: #testUnserializable ifAbsent: []
	]
]

{ #category : 'tests' }
SisTest >> testGetSettings [
	| url resp result |
	url := self baseUrl / 'get-settings'.
	resp := self get: url.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result isKindOf: Dictionary).
	self assert: (result includesKey: #stackSize)
]

{ #category : 'tests' }
SisTest >> testApplySettingsWithSnakeCaseKeys [
	"Test that snake_case keys are normalized to camelCase"
	| url postData resp result getUrl getResp getResult |
	url := self baseUrl / 'apply-settings'.
	postData := { ('settings' -> { ('stack_size' -> 150). ('custom_key' -> 'snakeCaseValue') } asDictionary) } asDictionary.
	resp := self post: url dictionary: postData.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'Settings applied successfully').

	"Verify settings were normalized to camelCase"
	getUrl := self baseUrl / 'get-settings'.
	getResp := self get: getUrl.
	self assert: (getResp at: #success).
	getResult := getResp at: #result.
	self assert: (getResult at: #stackSize) equals: 150.
	self assert: (getResult at: #customKey) equals: 'snakeCaseValue'
]

{ #category : 'tests' }
SisTest >> testApplySettingsWithMixedCaseKeys [
	"Test that both camelCase and snake_case keys can be used together"
	| url postData resp result getUrl getResp getResult |
	url := self baseUrl / 'apply-settings'.
	postData := { ('settings' -> { ('stackSize' -> 180). ('another_key' -> 'mixedValue') } asDictionary) } asDictionary.
	resp := self post: url dictionary: postData.
	self assert: (resp at: #success).
	result := resp at: #result.
	self assert: (result includesSubstring: 'Settings applied successfully').

	"Verify both settings were applied correctly"
	getUrl := self baseUrl / 'get-settings'.
	getResp := self get: getUrl.
	self assert: (getResp at: #success).
	getResult := getResp at: #result.
	self assert: (getResult at: #stackSize) equals: 180.
	self assert: (getResult at: #anotherKey) equals: 'mixedValue'
]
