import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/theme.dart';
import '../services/ai_service.dart';

class AiAssistantView extends StatefulWidget {
  final bool isDark;
  final String? initialQuery;

  const AiAssistantView({super.key, required this.isDark, this.initialQuery});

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
    "Compare sales between this week and last week",
    "List products by brand",
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleQuery(widget.initialQuery!);
      });
    }
  }

  void _addMessage(String text, bool isUser, {AiResponse? response}) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': isUser,
        'response': response,
      });
    });
    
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
        title: const Text("ERP Assistant"),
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
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  LinearProgressIndicator(
                    color: AppColors.primary(widget.isDark), 
                    backgroundColor: AppColors.primary(widget.isDark).withValues(alpha: 0.1),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "AI is processing your request...", 
                    style: TextStyle(fontSize: 11, color: AppColors.textMuted(widget.isDark), fontStyle: FontStyle.italic)
                  ),
                ],
              ),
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
            Image.asset('assets/images/ai_logo.png', width: 100, height: 100),
            const SizedBox(height: 24),
            Text("How can I help you today?", 
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textMain(widget.isDark))),
            const SizedBox(height: 12),
            Text("Ask questions about your sales, inventory, or stock levels.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.textMuted(widget.isDark))),
            const SizedBox(height: 32),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: _suggestedQueries.map((query) => ActionChip(
                label: Text(query, style: const TextStyle(fontSize: 11)),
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
          maxWidth: MediaQuery.of(context).size.width * 0.9,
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
            if (!isUser && response != null && response.data.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: response.visualType == 'chart' 
                  ? _buildBarChart(response.data)
                  : _buildDataTable(response.data),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(List<dynamic> data) {
    try {
      final String labelKey = (data.first as Map).keys.firstWhere((k) => k.toString().contains('name') || k.toString().contains('category') || k.toString().contains('date'), orElse: () => (data.first as Map).keys.first);
      final String valueKey = (data.first as Map).keys.firstWhere((k) => k.toString().contains('total') || k.toString().contains('qty') || k.toString().contains('amount') || k.toString().contains('count'), orElse: () => (data.first as Map).keys.last);

      final List<BarChartGroupData> groups = [];
      for (int i = 0; i < data.length && i < 5; i++) {
        final double val = double.tryParse(data[i][valueKey].toString()) ?? 0;
        groups.add(
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: val,
                color: AppColors.primary(widget.isDark),
                width: 16,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(4), topRight: Radius.circular(4)),
              )
            ],
          ),
        );
      }

      return Container(
        height: 200,
        padding: const EdgeInsets.only(top: 24, right: 16, left: 8),
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: groups.map((g) => g.barRods.first.toY).reduce((a, b) => a > b ? a : b) * 1.2,
            barTouchData: BarTouchData(enabled: true),
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    final int idx = value.toInt();
                    if (idx < 0 || idx >= data.length) return const SizedBox.shrink();
                    String label = data[idx][labelKey].toString();
                    if (label.length > 8) label = "${label.substring(0, 5)}...";
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(label, style: const TextStyle(fontSize: 8)),
                    );
                  },
                ),
              ),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: groups,
          ),
        ),
      );
    } catch (e) {
      return _buildDataTable(data);
    }
  }

  Widget _buildDataTable(List<dynamic> data) {
    if (data.isEmpty) return const SizedBox.shrink();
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
          headingRowHeight: 35,
          dataRowMinHeight: 35,
          dataRowMaxHeight: 35,
          columnSpacing: 15,
          columns: columns.map((col) => DataColumn(
            label: Text(col.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
          )).toList(),
          rows: data.take(10).map((row) => DataRow(
            cells: columns.map((col) => DataCell(
              Text(row[col]?.toString() ?? '-', style: const TextStyle(fontSize: 10)),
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
                hintText: "Ask anything about your business...",
                border: InputBorder.none,
                counterText: "",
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
