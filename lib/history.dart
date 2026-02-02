import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:visionmatecapstone/pallete.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  _HistoryPageState createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<QueryDocumentSnapshot>> _fetchHistory() async {
    // Fetch the documents from the 'history' collection
    QuerySnapshot snapshot = await _firestore.collection('history').get();
    return snapshot.docs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        backgroundColor: Pallete.primaryBlue,
      ),
      body: FutureBuilder<List<QueryDocumentSnapshot>>(
        future: _fetchHistory(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No history available.'));
          }

          // Extract the documents and build the list
          List<QueryDocumentSnapshot> documents = snapshot.data!;
          return ListView.builder(
            itemCount: documents.length,
            itemBuilder: (context, index) {
              var document = documents[index];
              // Safely access fields using data() and containsKey
              Map<String, dynamic> data =
                  document.data() as Map<String, dynamic>;

              String prompt = data.containsKey('prompt')
                  ? data['prompt']
                  : 'No prompt available';
              String response = data.containsKey('response')
                  ? data['response']
                  : 'No response available';
              Timestamp timestamp = data.containsKey('timestamp')
                  ? data['timestamp']
                  : Timestamp.now();
              String formattedTimestamp = timestamp.toDate().toString();

              return Card(
                elevation: 5,
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Prompt: $prompt',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text('Response: $response'),
                      const SizedBox(height: 8),
                      Text('Timestamp: $formattedTimestamp'),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
