from pathlib import Path
def ID(n):return '%024X'%n
def refs(a):return '('+','.join(map(ID,a))+')'
objects=[]
def add(n,t,s):objects.append(ID(n)+' = { isa = '+t+'; '+s+' };')
files=sorted(Path('App').glob('*.swift'))+[Path('App/Assets.xcassets')]
for i,f in enumerate(files):
 add(i+100,'PBXFileReference','lastKnownFileType = '+('sourcecode.swift' if f.suffix=='.swift' else 'folder.assetcatalog')+'; path = "'+str(f)+'"; sourceTree = "<group>";')
 add(i+200,'PBXBuildFile','fileRef = '+ID(i+100)+';')
add(1,'PBXProject',f'buildConfigurationList = {ID(2)}; compatibilityVersion = "Xcode 14.0"; mainGroup = {ID(3)}; productRefGroup = {ID(4)}; targets = {refs([5,20])}; developmentRegion = en; knownRegions = (en,Base);')
add(3,'PBXGroup',f'children = {refs(list(range(100,100+len(files)))+[4,28])}; sourceTree = "<group>";')
add(4,'PBXGroup',f'children = {refs([6,24])}; name = Products; sourceTree = "<group>";')
add(6,'PBXFileReference','explicitFileType = wrapper.application; path = FloorLens.app; sourceTree = BUILT_PRODUCTS_DIR;')
add(5,'PBXNativeTarget',f'buildConfigurationList = {ID(7)}; buildPhases = {refs([8,9,10])}; buildRules = (); dependencies = (); name = FloorLens; productName = FloorLens; productReference = {ID(6)}; productType = "com.apple.product-type.application";')
for n,t,fs in [(8,'Sources',range(200,199+len(files))),(9,'Frameworks',[]),(10,'Resources',[199+len(files)])]:
 add(n,'PBX'+t+'BuildPhase',f'files = {refs(fs)}; buildActionMask = 2147483647; runOnlyForDeploymentPostprocessing = 0;')
for n,k in [(2,11),(7,13)]:
 add(n,'XCConfigurationList',f'buildConfigurations = {refs([k,k+1])}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
 for i,c in enumerate(['Debug','Release']):
  settings='SDKROOT = iphoneos; IPHONEOS_DEPLOYMENT_TARGET = 18.0; SWIFT_VERSION = 5.0; CLANG_ENABLE_MODULES = YES;' if n==2 else '''PRODUCT_BUNDLE_IDENTIFIER = com.rclausing.floorlens; PRODUCT_NAME = FloorLens; TARGETED_DEVICE_FAMILY = "1"; DEVELOPMENT_TEAM = ; CODE_SIGN_STYLE = Automatic; GENERATE_INFOPLIST_FILE = YES; INFOPLIST_KEY_CFBundleDisplayName = "FloorLens"; INFOPLIST_FILE = App/Info.plist; INFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES; INFOPLIST_KEY_UISupportedInterfaceOrientations = "UIInterfaceOrientationPortrait"; ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon; MARKETING_VERSION = 2.0; CURRENT_PROJECT_VERSION = 3;'''
  if not i:settings+=' SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG; SWIFT_OPTIMIZATION_LEVEL = "-Onone";'
  add(k+i,'XCBuildConfiguration','name = '+c+'; buildSettings = {'+settings+'};')
add(20,'PBXNativeTarget',f'buildConfigurationList = {ID(21)}; buildPhases = {refs([22])}; buildRules = (); dependencies = {refs([23])}; name = FloorTests; productName = FloorTests; productReference = {ID(24)}; productType = "com.apple.product-type.bundle.ui-testing";')
add(21,'XCConfigurationList',f'buildConfigurations = {refs([25,26])}; defaultConfigurationName = Release; defaultConfigurationIsVisible = 0;')
add(22,'PBXSourcesBuildPhase',f'files = {refs([27])}; buildActionMask = 2147483647; runOnlyForDeploymentPostprocessing = 0;')
add(23,'PBXTargetDependency',f'target = {ID(5)}; targetProxy = {ID(29)};')
add(29,'PBXContainerItemProxy',f'containerPortal = {ID(1)}; proxyType = 1; remoteGlobalIDString = {ID(5)}; remoteInfo = FloorLens;')
add(24,'PBXFileReference','explicitFileType = wrapper.cfbundle; path = FloorTests.xctest; sourceTree = BUILT_PRODUCTS_DIR;')
for i,c in enumerate(['Debug','Release']):
 add(25+i,'XCBuildConfiguration','name = '+c+'; buildSettings = {PRODUCT_BUNDLE_IDENTIFIER = com.rclausing.floorlens.floortests; PRODUCT_NAME = FloorTests; TEST_TARGET_NAME = FloorLens; GENERATE_INFOPLIST_FILE = YES; TARGETED_DEVICE_FAMILY = "1"; DEVELOPMENT_TEAM = ; CODE_SIGN_STYLE = Automatic; };')
add(27,'PBXBuildFile','fileRef = '+ID(28)+';')
add(28,'PBXFileReference','lastKnownFileType = sourcecode.swift; path = UITests/FloorTests.swift; sourceTree = "<group>";')
testref=f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ID(20)}" BuildableName="FloorTests.xctest" BlueprintName="FloorTests" ReferencedContainer="container:FloorLens.xcodeproj"/>'
Path('FloorLens.xcodeproj/project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+'\n}; rootObject = '+ID(1)+'; }')
ref=f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{ID(5)}" BuildableName="FloorLens.app" BlueprintName="FloorLens" ReferencedContainer="container:FloorLens.xcodeproj"/>'
Path('FloorLens.xcodeproj/xcshareddata/xcschemes/FloorLens.xcscheme').write_text(f'''<Scheme version="1.7"><BuildAction><BuildActionEntries><BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{ref}</BuildActionEntry><BuildActionEntry buildForTesting="YES" buildForRunning="NO" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">{testref}</BuildActionEntry></BuildActionEntries></BuildAction><TestAction buildConfiguration="Debug"><Testables><TestableReference skipped="NO">{testref}</TestableReference></Testables></TestAction><LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB"><BuildableProductRunnable runnableDebuggingMode="0">{ref}</BuildableProductRunnable></LaunchAction><ProfileAction buildConfiguration="Release"><BuildableProductRunnable runnableDebuggingMode="0">{ref}</BuildableProductRunnable></ProfileAction><ArchiveAction buildConfiguration="Release"/></Scheme>''')
