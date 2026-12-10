Pod::Spec.new do |s|
  s.name             = 'pag_flutter_plus'
  s.version          = '0.1.0'
  s.summary          = 'Flutter plugin for rendering Tencent PAG animations.'
  s.description      = 'Embeds the native PAGView on iOS to render PAG animations with playback control.'
  s.homepage         = 'https://pag.io/'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'pag_flutter_plus' => '' }
  s.source           = { :path => '.' }

  s.source_files     = 'pag_flutter_plus/Sources/pag_flutter_plus/**/*.swift'
  s.dependency 'Flutter'
  s.dependency 'libpag', '4.5.106'
  s.platform = :ios, '15.0'

  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386'
  }
  s.swift_version = '5.0'
end
