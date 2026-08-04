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
    "What were our top 3 selling items in last month?",
    "Show me items with less than 10 units in stock",
    "Yesterday's total sales",
    "List products by brand",
  ];

  void _addMessage(String text, bool isUser, {AiResponse? response}) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': isUser,
        'response': response,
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
      if (mounted) setState(() => _isLoading = false);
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
                      return _buildChatBubble(_messages[index]);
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/ai_logo.png', width: 120, height: 120),
            const SizedBox(height: 24),
            Text("How can I help you today?", 
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
            const SizedBox(height: 16),
            Text("Ask about your sales, inventory, or product performance in plain English.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textMuted(widget.isDark))),
            const SizedBox(height: 32),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestedQueries.map((query) => ActionChip(
                label: Text(query, style: const TextStyle(fontSize: 12)),
                onPressed: () => _handleQuery(query),
                backgroundColor: AppColors.surface(widget.isDark),
                labelStyle: TextStyle(color: AppColors.primary(widget.isDark)),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> msg) {
    final bool isUser = msg['isUser'] ?? false;
    final AiResponse? response = msg['response'];
    final String text = msg['text'] ?? '';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.85,
        ),
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary(widget.isDark) : AppColors.surface(widget.isDark),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            if (!isUser)
              BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: TextStyle(color: isUser ? Colors.white : AppColors.textMain(widget.isDark), fontSize: 13)),
            if (!isUser && response != null && (response.context ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Text(
                  response.context!,
                  style: TextStyle(color: AppColors.textMuted(widget.isDark), fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ),
            if (!isUser && response != null && response.chartable && response.data.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: _buildDataVisual(response),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataVisual(AiResponse response) {
    final data = response.data;
    if (data.isEmpty) return const SizedBox.shrink();

    try {
      final displayData = data.take(10).toList();
      final columns = (data.first as Map<String, dynamic>).keys.toList();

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
            dataRowMinHeight: 40,
            dataRowMaxHeight: 40,
            columnSpacing: 15,
            columns: columns.map((col) => DataColumn(
              label: Text(col.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
            )).toList(),
            rows: displayData.map((row) => DataRow(
              cells: columns.map((col) => DataCell(
                Text(row[col]?.toString() ?? '-', style: const TextStyle(fontSize: 10)),
              )).toList(),
            )).toList(),
          ),
        ),
      );
    } catch (e) {
      return Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Text("Unable to display data table: ${e.toString()}", 
          style: const TextStyle(color: Colors.red, fontSize: 10, fontStyle: FontStyle.italic)),
      );
    }
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface(widget.isDark),
        border: Border(top: BorderSide(color: AppColors.border(widget.isDark))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _queryController,
              maxLength: 500,
              style: TextStyle(color: AppColors.textMain(widget.isDark), fontSize: 14),
              decoration: const InputDecoration(
                hintText: "Ask anything...",
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                counterText: "", // Hide the default counter
              ),
              onSubmitted: _handleQuery,
            ),
          ),
          IconButton(
            icon: Icon(Icons.send_rounded, color: AppColors.primary(widget.isDark)),
            onPressed: () => _handleQuery(_queryController.text),
          ),
        ],
      ),
    );
  }
}
