package com.rohitkumar.animusi

import com.ryanheise.audioservice.AudioServiceActivity

// Must extend AudioServiceActivity so audio_service receives the correct
// FlutterEngine; otherwise AudioService.init() throws at startup.
class MainActivity : AudioServiceActivity()
