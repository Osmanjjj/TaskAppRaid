#!/bin/bash

echo "🔧 Fixing iOS build configuration for HabitRaid..."

cd ios

echo "📦 Cleaning previous build artifacts..."
rm -rf ~/Library/Developer/Xcode/DerivedData/*
rm -rf Pods
rm -rf .symlinks
rm Podfile.lock

echo "🧹 Cleaning Flutter build cache..."
cd ..
flutter clean
flutter pub get

cd ios

echo "📝 Creating proper Podfile..."
cat > Podfile << 'EOF'
# Uncomment this line to define a global platform for your project
platform :ios, '13.0'

# CocoaPods analytics sends network stats synchronously affecting flutter build latency.
ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  generated_xcode_build_settings_path = File.expand_path(File.join('..', 'Flutter', 'Generated.xcconfig'), __FILE__)
  unless File.exist?(generated_xcode_build_settings_path)
    raise "#{generated_xcode_build_settings_path} must exist. If you're running pod install manually, make sure flutter pub get is executed first"
  end

  File.foreach(generated_xcode_build_settings_path) do |line|
    matches = line.match(/FLUTTER_ROOT\=(.*)/)
    return matches[1].strip if matches
  end
  raise "FLUTTER_ROOT not found in #{generated_xcode_build_settings_path}. Try deleting Generated.xcconfig, then run flutter pub get"
end

require File.expand_path(File.join('packages', 'flutter_tools', 'bin', 'podhelper'), flutter_root)

flutter_ios_podfile_setup

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
  
  # Fix for Xcode 16.4
  target 'RunnerTests' do
    inherit! :search_paths
  end
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    
    target.build_configurations.each do |config|
      # Ensure minimum deployment target
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
      
      # Disable code signing for simulator builds
      config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
      config.build_settings['CODE_SIGNING_REQUIRED'] = 'NO'
      config.build_settings['CODE_SIGN_IDENTITY'] = ''
      config.build_settings['EXPANDED_CODE_SIGN_IDENTITY'] = ''
      
      # Fix for newer Xcode versions
      config.build_settings['ENABLE_BITCODE'] = 'NO'
      
      # Fix Swift version for RevenueCat
      if target.name == 'PurchasesHybridCommon' || target.name == 'PurchasesHybridCommonUI' || target.name == 'RevenueCat' || target.name == 'RevenueCatUI'
        config.build_settings['SWIFT_VERSION'] = '5.0'
      end
    end
  end
  
  # Fix for Xcode 16.4 compatibility
  installer.generated_projects.each do |project|
    project.targets.each do |target|
      target.build_configurations.each do |config|
        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
      end
    end
  end
end
EOF

echo "🔧 Fixing project settings..."
# Update project.pbxproj to disable code signing
sed -i '' 's/CODE_SIGN_STYLE = Manual;/CODE_SIGN_STYLE = Manual;\
				CODE_SIGNING_ALLOWED = NO;\
				CODE_SIGNING_REQUIRED = NO;/g' Runner.xcodeproj/project.pbxproj

echo "📦 Installing CocoaPods dependencies..."
pod install --repo-update

echo "✅ iOS build configuration fixed!"
echo ""
echo "Now you can run:"
echo "  flutter run -d ios"
echo "or"
echo "  open Runner.xcworkspace"