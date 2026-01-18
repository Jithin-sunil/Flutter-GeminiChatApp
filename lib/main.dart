import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

void main() {
  runApp(const GeminiBotApp());
}

class GeminiBotApp extends StatelessWidget {
  const GeminiBotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gemini Chatbot',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // 1. Controller for the text input
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  // 2. State to handle loading animation
  bool _isLoading = false;

  // 3. List to store chat history (Message, isUser)
  final List<ChatMessage> _messages = [];

  // 4. Gemini Model & Chat Session
  late final GenerativeModel _model;
  late final ChatSession _chatSession;

 @override
  void initState() {
    super.initState();
    // Initialize the model
    _model = GenerativeModel(
      model: 'gemini-2.5-flash-lite', 
      apiKey: 'AIzaSyD6voc2gC5zDZ4s5sPMrX7WhGNbDvH9mLc', // ⚠️ Put your actual key here
      
      // --- ADD THIS BLOCK ---
      systemInstruction: Content.system(
        'You are a helpful medical assistant specialized in menstrual health. '
        'Your role is to answer questions strictly related to periods, '
        'menstrual cycles, ovulation, and reproductive health hygiene. '
        'You must answer all questions in English. '
        'If a user asks about a topic unrelated to menstrual health (e.g., math, '
        'sports, coding, general news), you must politely decline and say: '
        '"I cant answer to that question."'
        'Do not provide medical diagnoses. Always advise users to consult a '
        'doctor for specific medical concerns.'
      ),
      // ----------------------
    );
    
    // Initialize the chat session
    _chatSession = _model.startChat();
  }
 

  void _sendMessage() async {
    final message = _textController.text;
    if (message.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: message, isUser: true));
      _isLoading = true;
    });

    _textController.clear();
    _scrollToBottom();

    try {
      // Send message to Gemini
      final response = await _chatSession.sendMessage(
        Content.text(message),
      );

      setState(() {
        _messages.add(ChatMessage(
          text: response.text ?? "No response", 
          isUser: false
        ));
        _isLoading = false;
      });
      
      _scrollToBottom();
      
    } catch (e) {
      debugPrint("Error sending message: $e");
      setState(() {
        _messages.add(ChatMessage(
          text: "Error: ${e.toString()}", 
          isUser: false, 
          isError: true
        ));
        _isLoading = false;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini Bot'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          // Chat History List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: _messages.length,
              padding: const EdgeInsets.all(16),
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return MessageBubble(message: msg);
              },
            ),
          ),
          
          // Loading Indicator
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            ),

          // Input Field
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: InputDecoration(
                      hintText: 'Ask Gemini...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, 
                        vertical: 10
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isLoading ? null : _sendMessage,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Helper Widgets & Classes ---

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;

  ChatMessage({
    required this.text, 
    required this.isUser, 
    this.isError = false
  });
}

class MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const MessageBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: message.isError 
              ? Colors.red.shade100 
              : (message.isUser 
                  ? Theme.of(context).colorScheme.primaryContainer 
                  : Theme.of(context).colorScheme.secondaryContainer),
          borderRadius: BorderRadius.circular(12),
        ),
        // Use MarkdownBody to render formatted text from Gemini
        child: MarkdownBody(
          data: message.text,
          selectable: true, 
        ),
      ),
    );
  }
}