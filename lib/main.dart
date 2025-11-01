import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:contacts_service/contacts_service.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Assistant',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const VoiceAssistantPage(),
    );
  }
}

class VoiceAssistantPage extends StatefulWidget {
  const VoiceAssistantPage({super.key});

  @override
  State<VoiceAssistantPage> createState() => _VoiceAssistantPageState();
}

class _VoiceAssistantPageState extends State<VoiceAssistantPage> {
  // Initialize core functionality
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isAssistantEnabled = false;
  List<Contact> _contacts = [];

  @override
  void initState() {
    super.initState();
    _initializeAssistant();
  }

  // Initialize speech recognition and text-to-speech
  Future<void> _initializeAssistant() async {
    await _speechToText.initialize();
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.9);
  }

  // Request necessary permissions
  Future<void> _requestPermissions() async {
    await Permission.microphone.request();
    await Permission.contacts.request();
    await Permission.phone.request();
  }

  // Load contacts from the device
  Future<void> _loadContacts() async {
    if (await Permission.contacts.isGranted) {
      final contacts = await ContactsService.getContacts();
      setState(() {
        _contacts = contacts.toList();
      });
    }
  }

  // Toggle voice assistant
  void _toggleAssistant() async {
    if (!_isAssistantEnabled) {
      await _requestPermissions();
      await _loadContacts();
      _startListening();
      _speak("Voice assistant activated");
    } else {
      _stopListening();
      _speak("Voice assistant deactivated");
    }

    setState(() {
      _isAssistantEnabled = !_isAssistantEnabled;
    });
  }

  // Start listening for voice commands
  void _startListening() {
    _speechToText.listen(
      onResult: _handleSpeechResult,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: false,
      onSoundLevelChange: null,
      cancelOnError: true,
      listenMode: ListenMode.confirmation,
    );
  }

  // Stop listening for voice commands
  void _stopListening() {
    _speechToText.stop();
  }

  // Handle speech recognition results
  void _handleSpeechResult(SpeechRecognitionResult result) {
    if (result.finalResult) {
      String command = result.recognizedWords.toLowerCase();

      // Handle call commands
      if (command.startsWith("call ")) {
        String contactName = command.substring(5).trim();
        _handleCallCommand(contactName);
      }
      // Handle incoming call commands
      else if (command == "answer") {
        // Handle answer call logic here
        _speak("Answering call");
      } else if (command == "cancel") {
        // Handle reject call logic here
        _speak("Rejecting call");
      }

      // Restart listening after processing command
      if (_isAssistantEnabled) {
        _startListening();
      }
    }
  }

  // Handle call commands
  Future<void> _handleCallCommand(String contactName) async {
    final matchingContacts =
        _contacts.where((contact) {
          final name = contact.displayName?.toLowerCase() ?? "";
          return name == contactName;
        }).toList();

    if (matchingContacts.isNotEmpty) {
      final contact = matchingContacts.first;
      final phone = contact.phones?.first.value;

      if (phone != null) {
        await _speak("Calling ${contact.displayName}");
        await FlutterPhoneDirectCaller.callNumber(phone);
      } else {
        await _speak("No phone number found for ${contact.displayName}");
      }
    } else {
      await _speak("Contact $contactName not found");
    }
  }

  // Text-to-speech helper function
  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Large, accessible toggle button
            SizedBox(
              width: 200,
              height: 200,
              child: Semantics(
                button: true,
                enabled: true,
                label:
                    _isAssistantEnabled
                        ? 'Turn off voice assistant'
                        : 'Turn on voice assistant',
                child: Material(
                  elevation: 4,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _toggleAssistant,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isAssistantEnabled ? Colors.green : Colors.red,
                      ),
                      child: Center(
                        child: Icon(
                          _isAssistantEnabled ? Icons.mic : Icons.mic_off,
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _isAssistantEnabled
                  ? "Voice Assistant ON"
                  : "Voice Assistant OFF",
              style: Theme.of(context).textTheme.headlineSmall,
              semanticsLabel:
                  _isAssistantEnabled
                      ? "Voice Assistant is ON"
                      : "Voice Assistant is OFF",
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _speechToText.cancel();
    _flutterTts.stop();
    super.dispose();
  }
}
