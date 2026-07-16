import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../services/ai_service.dart';

class AiAssistantView extends StatefulWidget {
  final bool isDark;

  const AiAssistantView({super.key, required this.isDark});

  @override
  State<AiAssistantView> createState() => _AiAssistantViewState();
}

class _AiAssistantViewState extends State<AiAssistantView> {
  final TextEditingController _queryController = TextEditingController();
  final AiService _aiService = AiService();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  final List<String> _suggestedQueries = [
    "What are my top 3 selling items?",
    "Show items with low stock (less than 10)",
    "What was yesterday's total sales?",
    "List products by brand",
  ];

  void _addMessage(String text, bool isUser, {AiResponse? response}) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': isUser,
        'response': response,
        'timestamp': DateTime.now(),
      });
    });
    
    // Scroll to bottom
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

  Future<void> _handleQuery(String query) async {
    if (query.trim().isEmpty) return;

    _addMessage(query, true);
    _queryController.clear();

    setState(() => _isLoading = true);

    try {
      final response = await _aiService.queryAssistant(query);
      _addMessage(response.answer, false, response: response);
    } catch (e) {
      _addMessage("Sorry, I encountered an error: ${e.toString()}", false);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(widget.isDark),
      appBar: AppBar(
        title: const Text("Ask ERP Assistant"),
        backgroundColor: AppColors.surface(widget.isDark),
        foregroundColor: AppColors.textMain(widget.isDark),
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildWelcomeState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      return _buildChatBubble(msg);
                    },
                  ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: CircularProgressIndicator(),
            ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildWelcomeState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.auto_awesome,
              size: 64,
              color: AppColors.primary,
            ),
            const SizedBox(height: 24),
            Text(
              "How can I help you today?",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textMain(widget.isDark),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Ask about your sales, inventory, or product performance in plain English.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted(widget.isDark),
              ),
            ),
            const SizedBox(height: 32),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestedQueries.map((query) => ActionChip(
                label: Text(query),
                onPressed: () => _handleQuery(query),
                backgroundColor: AppColors.surface(widget.isDark),
                labelStyle: TextStyle(color: AppColors.primary),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> msg) {
    final bool isUser = msg['isUser'];
    final AiResponse? response = msg['response'];

    return Column(
      crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8,
          ),
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isUser 
                ? AppColors.primary 
                : AppColors.surface(widget.isDark),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isUser ? 16 : 0),
              bottomRight: Radius.circular(isUser ? 0 : 16),
            ),
            boxShadow: [
              if (!isUser)
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg['text'],
                style: TextStyle(
                  color: isUser ? Colors.white : AppColors.textMain(widget.isDark),
                ),
              ),
              if (!isUser && response != null && response.data.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: _buildDataVisual(response),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDataVisual(AiResponse response) {
    if (response.data.isEmpty) return const SizedBox.shrink();

    // Limit to 5 rows for the preview
    final displayData = response.data.take(10).toList();
    final columns = response.data.first.keys.toList();

    return Container(
      decoration: BoxDecoration(
        color: widget.isDark ? Colors.black26 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border(widget.isDark)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          dataRowMaxHeight: 40,
          columnSpacing: 20,
          columns: columns.map((col) => DataColumn(
            label: Text(
              col.toString().toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          )).toList(),
          rows: displayData.map((row) => DataRow(
            cells: columns.map((col) => DataCell(
              Text(
                row[col]?.toString() ?? '-',
                style: const TextStyle(fontSize: 12),
              ),
            )).toList(),
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(
          top: BorderSide(color: AppColors.border(widget.isDark)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _queryController,
              decoration: const InputDecoration(
                hintText: "Ask anything about your store...",
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              onSubmitted: _handleQuery,
            ),
          ),
          IconButton(
            icon: Icon(Icons.send_rounded, color: AppColors.primary),
            onPressed: () => _handleQuery(_queryController.text),
          ),
        ],
      ),
    );
  }
}
