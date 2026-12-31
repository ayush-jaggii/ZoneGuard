#!/usr/bin/env python3
"""Generates a native ZoneGuard.xcodeproj with ZoneGuardiOS and ZoneGuardWatch targets."""

import os
import hashlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJ_DIR = os.path.join(ROOT, "ZoneGuard.xcodeproj")
os.makedirs(os.path.join(PROJ_DIR, "xcshareddata", "xcschemes"), exist_ok=True)


def uid(label: str) -> str:
    return hashlib.sha1(f"ZoneGuard:{label}".encode("utf-8")).hexdigest()[:24].upper()


def collect_swift_files(rel_dir: str) -> list[str]:
    result = []
    abs_dir = os.path.join(ROOT, rel_dir)
    for dirpath, _, filenames in os.walk(abs_dir):
        for fn in sorted(filenames):
            if fn.endswith(".swift"):
                full = os.path.join(dirpath, fn)
                result.append(os.path.relpath(full, ROOT))
    return sorted(result)


shared_files = collect_swift_files("ZoneGuardShared")
ios_files = collect_swift_files("ZoneGuardiOS")
watch_files = collect_swift_files("ZoneGuardWatch")

# Build objects
pbx_file_refs = []
pbx_build_files = []
ios_source_build_ids = []
watch_source_build_ids = []

all_swift = sorted(set(shared_files + ios_files + watch_files))
file_ref_map = {}

for path in all_swift:
    fref_id = uid(f"fref:{path}")
    file_ref_map[path] = fref_id
    name = os.path.basename(path)
    pbx_file_refs.append(
        f'\t\t{fref_id} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; name = "{name}"; path = "{path}"; sourceTree = "<group>"; }};'
    )

# Non-swift config files
config_files = [
    ("ZoneGuardiOS/App/Info.plist", "text.plist.xml"),
    ("ZoneGuardiOS/App/ZoneGuardiOS.entitlements", "text.plist.entitlements"),
    ("ZoneGuardiOS/App/Assets.xcassets", "folder.assetcatalog"),
    ("ZoneGuardWatch/App/Info.plist", "text.plist.xml"),
    ("ZoneGuardWatch/App/ZoneGuardWatch.entitlements", "text.plist.entitlements"),
    ("ZoneGuardWatch/App/Assets.xcassets", "folder.assetcatalog"),
]
for path, ftype in config_files:
    fref_id = uid(f"fref:{path}")
    file_ref_map[path] = fref_id
    name = os.path.basename(path)
    pbx_file_refs.append(
        f'\t\t{fref_id} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = {ftype}; name = "{name}"; path = "{path}"; sourceTree = "<group>"; }};'
    )

# Asset catalog build files
ios_assets_bid = uid("res:ios:Assets.xcassets")
watch_assets_bid = uid("res:watch:Assets.xcassets")
pbx_build_files.append(
    f'\t\t{ios_assets_bid} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {file_ref_map["ZoneGuardiOS/App/Assets.xcassets"]} /* Assets.xcassets */; }};'
)
pbx_build_files.append(
    f'\t\t{watch_assets_bid} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {file_ref_map["ZoneGuardWatch/App/Assets.xcassets"]} /* Assets.xcassets */; }};'
)

# Product refs
ios_app_ref = uid("prod:ZoneGuardiOS.app")
watch_app_ref = uid("prod:ZoneGuardWatch.app")
pbx_file_refs.append(
    f'\t\t{ios_app_ref} /* ZoneGuardiOS.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = ZoneGuardiOS.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
)
pbx_file_refs.append(
    f'\t\t{watch_app_ref} /* ZoneGuardWatch.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = ZoneGuardWatch.app; sourceTree = BUILT_PRODUCTS_DIR; }};'
)

# Build files for iOS target (shared + ios)
for path in shared_files + ios_files:
    bid = uid(f"build:ios:{path}")
    ios_source_build_ids.append(bid)
    pbx_build_files.append(
        f'\t\t{bid} /* {os.path.basename(path)} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref_map[path]} /* {os.path.basename(path)} */; }};'
    )

# Build files for Watch target (shared + watch)
for path in shared_files + watch_files:
    bid = uid(f"build:watch:{path}")
    watch_source_build_ids.append(bid)
    pbx_build_files.append(
        f'\t\t{bid} /* {os.path.basename(path)} in Sources */ = {{isa = PBXBuildFile; fileRef = {file_ref_map[path]} /* {os.path.basename(path)} */; }};'
    )

# Embed watch app build file
embed_watch_bid = uid("embed:ZoneGuardWatch.app")
pbx_build_files.append(
    f'\t\t{embed_watch_bid} /* ZoneGuardWatch.app in Embed Watch Content */ = {{isa = PBXBuildFile; fileRef = {watch_app_ref} /* ZoneGuardWatch.app */; settings = {{ATTRIBUTES = (RemoveHeadersOnCopy, ); }}; }};'
)

# Groups
main_group_id = uid("group:main")
products_group_id = uid("group:products")
shared_group_id = uid("group:shared")
ios_group_id = uid("group:ios")
watch_group_id = uid("group:watch")

shared_children = ",\n".join(f"\t\t\t\t{file_ref_map[p]} /* {os.path.basename(p)} */" for p in shared_files)
ios_children = ",\n".join(
    f"\t\t\t\t{file_ref_map[p]} /* {os.path.basename(p)} */"
    for p in ios_files + ["ZoneGuardiOS/App/Info.plist", "ZoneGuardiOS/App/ZoneGuardiOS.entitlements", "ZoneGuardiOS/App/Assets.xcassets"]
)
watch_children = ",\n".join(
    f"\t\t\t\t{file_ref_map[p]} /* {os.path.basename(p)} */"
    for p in watch_files + ["ZoneGuardWatch/App/Info.plist", "ZoneGuardWatch/App/ZoneGuardWatch.entitlements", "ZoneGuardWatch/App/Assets.xcassets"]
)

# Targets & phases
proj_id = uid("project:ZoneGuard")
ios_target_id = uid("target:ZoneGuardiOS")
watch_target_id = uid("target:ZoneGuardWatch")

ios_sources_phase = uid("phase:ios:sources")
ios_frameworks_phase = uid("phase:ios:frameworks")
ios_resources_phase = uid("phase:ios:resources")
ios_embed_watch_phase = uid("phase:ios:embedWatch")

watch_sources_phase = uid("phase:watch:sources")
watch_frameworks_phase = uid("phase:watch:frameworks")
watch_resources_phase = uid("phase:watch:resources")

watch_dep_proxy = uid("proxy:watch")
watch_dep_id = uid("dep:watch")

# Build configs
proj_cfg_list = uid("cfglist:project")
proj_debug = uid("cfg:project:debug")
proj_release = uid("cfg:project:release")

ios_cfg_list = uid("cfglist:ios")
ios_debug = uid("cfg:ios:debug")
ios_release = uid("cfg:ios:release")

watch_cfg_list = uid("cfglist:watch")
watch_debug = uid("cfg:watch:debug")
watch_release = uid("cfg:watch:release")

ios_sources_entries = ",\n".join(f"\t\t\t\t{bid}" for bid in ios_source_build_ids)
watch_sources_entries = ",\n".join(f"\t\t\t\t{bid}" for bid in watch_source_build_ids)

pbxproj = f"""// !$*UTF8*$!
{{
	archiveVersion = 1;
	classes = {{
	}};
	objectVersion = 56;
	objects = {{

/* Begin PBXBuildFile section */
{chr(10).join(pbx_build_files)}
/* End PBXBuildFile section */

/* Begin PBXContainerItemProxy section */
		{watch_dep_proxy} /* PBXContainerItemProxy */ = {{
			isa = PBXContainerItemProxy;
			containerPortal = {proj_id} /* Project object */;
			proxyType = 1;
			remoteGlobalIDString = {watch_target_id};
			remoteInfo = ZoneGuardWatch;
		}};
/* End PBXContainerItemProxy section */

/* Begin PBXCopyFilesBuildPhase section */
		{ios_embed_watch_phase} /* Embed Watch Content */ = {{
			isa = PBXCopyFilesBuildPhase;
			buildActionMask = 2147483647;
			dstPath = "$(CONTENTS_FOLDER_PATH)/Watch";
			dstSubfolderSpec = 16;
			files = (
				{embed_watch_bid} /* ZoneGuardWatch.app in Embed Watch Content */,
			);
			name = "Embed Watch Content";
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXCopyFilesBuildPhase section */

/* Begin PBXFileReference section */
{chr(10).join(pbx_file_refs)}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
		{ios_frameworks_phase} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{watch_frameworks_phase} /* Frameworks */ = {{
			isa = PBXFrameworksBuildPhase;
			buildActionMask = 2147483647;
			files = (
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
		{main_group_id} = {{
			isa = PBXGroup;
			children = (
				{shared_group_id} /* ZoneGuardShared */,
				{ios_group_id} /* ZoneGuardiOS */,
				{watch_group_id} /* ZoneGuardWatch */,
				{products_group_id} /* Products */,
			);
			sourceTree = "<group>";
		}};
		{shared_group_id} /* ZoneGuardShared */ = {{
			isa = PBXGroup;
			children = (
{shared_children},
			);
			name = ZoneGuardShared;
			sourceTree = "<group>";
		}};
		{ios_group_id} /* ZoneGuardiOS */ = {{
			isa = PBXGroup;
			children = (
{ios_children},
			);
			name = ZoneGuardiOS;
			sourceTree = "<group>";
		}};
		{watch_group_id} /* ZoneGuardWatch */ = {{
			isa = PBXGroup;
			children = (
{watch_children},
			);
			name = ZoneGuardWatch;
			sourceTree = "<group>";
		}};
		{products_group_id} /* Products */ = {{
			isa = PBXGroup;
			children = (
				{ios_app_ref} /* ZoneGuardiOS.app */,
				{watch_app_ref} /* ZoneGuardWatch.app */,
			);
			name = Products;
			sourceTree = "<group>";
		}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
		{ios_target_id} /* ZoneGuardiOS */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {ios_cfg_list} /* Build configuration list for PBXNativeTarget "ZoneGuardiOS" */;
			buildPhases = (
				{ios_sources_phase} /* Sources */,
				{ios_frameworks_phase} /* Frameworks */,
				{ios_resources_phase} /* Resources */,
				{ios_embed_watch_phase} /* Embed Watch Content */,
			);
			buildRules = (
			);
			dependencies = (
				{watch_dep_id} /* PBXTargetDependency */,
			);
			name = ZoneGuardiOS;
			productName = ZoneGuardiOS;
			productReference = {ios_app_ref} /* ZoneGuardiOS.app */;
			productType = "com.apple.product-type.application";
		}};
		{watch_target_id} /* ZoneGuardWatch */ = {{
			isa = PBXNativeTarget;
			buildConfigurationList = {watch_cfg_list} /* Build configuration list for PBXNativeTarget "ZoneGuardWatch" */;
			buildPhases = (
				{watch_sources_phase} /* Sources */,
				{watch_frameworks_phase} /* Frameworks */,
				{watch_resources_phase} /* Resources */,
			);
			buildRules = (
			);
			dependencies = (
			);
			name = ZoneGuardWatch;
			productName = ZoneGuardWatch;
			productReference = {watch_app_ref} /* ZoneGuardWatch.app */;
			productType = "com.apple.product-type.application";
		}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
		{proj_id} /* Project object */ = {{
			isa = PBXProject;
			attributes = {{
				BuildIndependentTargetsInParallel = 1;
				LastUpgradeCheck = 2730;
				TargetAttributes = {{
					{ios_target_id} = {{
						DevelopmentTeam = "";
						ProvisioningStyle = Automatic;
					}};
					{watch_target_id} = {{
						DevelopmentTeam = "";
						ProvisioningStyle = Automatic;
					}};
				}};
			}};
			buildConfigurationList = {proj_cfg_list} /* Build configuration list for PBXProject "ZoneGuard" */;
			compatibilityVersion = "Xcode 14.0";
			developmentRegion = en;
			hasScannedForEncodings = 0;
			knownRegions = (
				en,
				Base,
			);
			mainGroup = {main_group_id};
			productRefGroup = {products_group_id} /* Products */;
			projectDirPath = "";
			projectRoot = "";
			targets = (
				{ios_target_id} /* ZoneGuardiOS */,
				{watch_target_id} /* ZoneGuardWatch */,
			);
		}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
		{ios_resources_phase} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
				{ios_assets_bid} /* Assets.xcassets in Resources */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{watch_resources_phase} /* Resources */ = {{
			isa = PBXResourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
				{watch_assets_bid} /* Assets.xcassets in Resources */,
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
		{ios_sources_phase} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
{ios_sources_entries},
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
		{watch_sources_phase} /* Sources */ = {{
			isa = PBXSourcesBuildPhase;
			buildActionMask = 2147483647;
			files = (
{watch_sources_entries},
			);
			runOnlyForDeploymentPostprocessing = 0;
		}};
/* End PBXSourcesBuildPhase section */

/* Begin PBXTargetDependency section */
		{watch_dep_id} /* PBXTargetDependency */ = {{
			isa = PBXTargetDependency;
			target = {watch_target_id} /* ZoneGuardWatch */;
			targetProxy = {watch_dep_proxy} /* PBXContainerItemProxy */;
		}};
/* End PBXTargetDependency section */

/* Begin XCBuildConfiguration section */
		{proj_debug} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = dwarf;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				ENABLE_TESTABILITY = YES;
				MTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
				ONLY_ACTIVE_ARCH = YES;
				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
				SWIFT_OPTIMIZATION_LEVEL = "-Onone";
				SWIFT_VERSION = 6.0;
			}};
			name = Debug;
		}};
		{proj_release} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ALWAYS_SEARCH_USER_PATHS = NO;
				CLANG_ENABLE_MODULES = YES;
				COPY_PHASE_STRIP = NO;
				DEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
				ENABLE_NS_ASSERTIONS = NO;
				ENABLE_STRICT_OBJC_MSGSEND = YES;
				SWIFT_COMPILATION_MODE = wholemodule;
				SWIFT_VERSION = 6.0;
			}};
			name = Release;
		}};
		{ios_debug} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				CODE_SIGN_ENTITLEMENTS = ZoneGuardiOS/App/ZoneGuardiOS.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = ZoneGuardiOS/App/Info.plist;
				IPHONEOS_DEPLOYMENT_TARGET = 26.0;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.example.zoneguard;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = iphoneos;
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_STRICT_CONCURRENCY = targeted;
				TARGETED_DEVICE_FAMILY = "1";
			}};
			name = Debug;
		}};
		{ios_release} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				CODE_SIGN_ENTITLEMENTS = ZoneGuardiOS/App/ZoneGuardiOS.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = ZoneGuardiOS/App/Info.plist;
				IPHONEOS_DEPLOYMENT_TARGET = 26.0;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.example.zoneguard;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = iphoneos;
				SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_STRICT_CONCURRENCY = targeted;
				TARGETED_DEVICE_FAMILY = "1";
			}};
			name = Release;
		}};
		{watch_debug} /* Debug */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				CODE_SIGN_ENTITLEMENTS = ZoneGuardWatch/App/ZoneGuardWatch.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = ZoneGuardWatch/App/Info.plist;
				INFOPLIST_KEY_WKCompanionAppBundleIdentifier = com.example.zoneguard;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.example.zoneguard.watchkitapp;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = watchos;
				SKIP_INSTALL = YES;
				SUPPORTED_PLATFORMS = "watchos watchsimulator";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_STRICT_CONCURRENCY = targeted;
				TARGETED_DEVICE_FAMILY = "4";
				WATCHOS_DEPLOYMENT_TARGET = 26.0;
			}};
			name = Debug;
		}};
		{watch_release} /* Release */ = {{
			isa = XCBuildConfiguration;
			buildSettings = {{
				ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
				CODE_SIGN_ENTITLEMENTS = ZoneGuardWatch/App/ZoneGuardWatch.entitlements;
				CODE_SIGN_STYLE = Automatic;
				CURRENT_PROJECT_VERSION = 1;
				DEVELOPMENT_TEAM = "";
				GENERATE_INFOPLIST_FILE = NO;
				INFOPLIST_FILE = ZoneGuardWatch/App/Info.plist;
				INFOPLIST_KEY_WKCompanionAppBundleIdentifier = com.example.zoneguard;
				LD_RUNPATH_SEARCH_PATHS = (
					"$(inherited)",
					"@executable_path/Frameworks",
				);
				MARKETING_VERSION = 1.0;
				PRODUCT_BUNDLE_IDENTIFIER = com.example.zoneguard.watchkitapp;
				PRODUCT_NAME = "$(TARGET_NAME)";
				SDKROOT = watchos;
				SKIP_INSTALL = YES;
				SUPPORTED_PLATFORMS = "watchos watchsimulator";
				SWIFT_EMIT_LOC_STRINGS = YES;
				SWIFT_STRICT_CONCURRENCY = targeted;
				TARGETED_DEVICE_FAMILY = "4";
				WATCHOS_DEPLOYMENT_TARGET = 26.0;
			}};
			name = Release;
		}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
		{proj_cfg_list} /* Build configuration list for PBXProject "ZoneGuard" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{proj_debug} /* Debug */,
				{proj_release} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{ios_cfg_list} /* Build configuration list for PBXNativeTarget "ZoneGuardiOS" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{ios_debug} /* Debug */,
				{ios_release} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
		{watch_cfg_list} /* Build configuration list for PBXNativeTarget "ZoneGuardWatch" */ = {{
			isa = XCConfigurationList;
			buildConfigurations = (
				{watch_debug} /* Debug */,
				{watch_release} /* Release */,
			);
			defaultConfigurationIsVisible = 0;
			defaultConfigurationName = Release;
		}};
/* End XCConfigurationList section */
	}};
	rootObject = {proj_id} /* Project object */;
}}
"""

with open(os.path.join(PROJ_DIR, "project.pbxproj"), "w", encoding="utf-8") as f:
    f.write(pbxproj)

def write_scheme(name: str, target_id: str, product_name: str):
    scheme_xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme
   LastUpgradeVersion = "2730"
   version = "1.7">
   <BuildAction
      parallelizeBuildables = "YES"
      buildImplicitDependencies = "YES">
      <BuildActionEntries>
         <BuildActionEntry
            buildForTesting = "YES"
            buildForRunning = "YES"
            buildForProfiling = "YES"
            buildForArchiving = "YES"
            buildForAnalyzing = "YES">
            <BuildableReference
               BuildableIdentifier = "primary"
               BlueprintIdentifier = "{target_id}"
               BuildableName = "{product_name}.app"
               BlueprintName = "{name}"
               ReferencedContainer = "container:ZoneGuard.xcodeproj">
            </BuildableReference>
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <LaunchAction
      buildConfiguration = "Debug"
      selectedDebuggerIdentifier = "Xcode.DebuggerFoundation.Debugger.LLDB"
      selectedLauncherIdentifier = "Xcode.DebuggerFoundation.Launcher.LLDB"
      launchStyle = "0"
      useCustomWorkingDirectory = "NO"
      ignoresPersistentStateOnLaunch = "NO"
      debugDocumentVersioning = "YES"
      debugServiceExtension = "internal"
      allowLocationSimulation = "YES">
      <BuildableProductRunnable
         runnableDebuggingMode = "0">
         <BuildableReference
            BuildableIdentifier = "primary"
            BlueprintIdentifier = "{target_id}"
            BuildableName = "{product_name}.app"
            BlueprintName = "{name}"
            ReferencedContainer = "container:ZoneGuard.xcodeproj">
         </BuildableReference>
      </BuildableProductRunnable>
   </LaunchAction>
</Scheme>
"""
    with open(os.path.join(PROJ_DIR, "xcshareddata", "xcschemes", f"{name}.xcscheme"), "w", encoding="utf-8") as f:
        f.write(scheme_xml)

write_scheme("ZoneGuardiOS", ios_target_id, "ZoneGuardiOS")
write_scheme("ZoneGuardWatch", watch_target_id, "ZoneGuardWatch")

print(f"Generated ZoneGuard.xcodeproj with {len(shared_files)} shared, {len(ios_files)} iOS, {len(watch_files)} watch files.")
