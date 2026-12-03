import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_theme.dart';
import '../services/ai_service.dart';

class AiAssistantView extends StatefulWidget {
  final bool isDark;
  final String? initialQuery;

  const AiAssistantView({
    super.key,
    required this.isDark,
    this.initialQuery,
  });

  @override
  State<AiAssistantView> createState() => _AiAssistantViewState();
}

class _AiAssistantViewState extends State<AiAssistantView> {
  final TextEditingController _queryController = TextEditingController();
  final AiService _aiService = AiService();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];
  bool _isLoading = false;

  final List<Map<String, dynamic>> _suggestedPrompts = [
    {
      "icon": Icons.star_rounded,
      "color": AppColors.amber500,
      "text": "What were our top 5 selling items last month?",
    },
    {
      "icon": Icons.warning_amber_rounded,
      "color": AppColors.rose500,
      "text": "Show me items with less than 10 units in stock",
    },
    {
      "icon": Icons.compare_arrows_rounded,
      "color": AppColors.indigo500,
      "text": "Compare sales velocity between this week and last week",
    },
    {
      "icon": Icons.account_balance_wallet_rounded,
      "color": AppColors.emerald500,
      "text": "What is the total tied-up capital in inventory by category?",
    },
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

  @override
  void dispose() {
    _queryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addMessage(String text, bool isUser, {AiResponse? response}) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': isUser,
        'response': response,
        'timestamp': DateTime.now(),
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
    final clean = query.trim();
    if (clean.isEmpty) return;

    _addMessage(clean, true);
    _queryController.clear();

    setState(() => _isLoading = true);

    try {
      final response = await _aiService.queryAssistant(clean);
      _addMessage(response.answer, false, response: response);
    } catch (e) {
      _addMessage("Sorry, I encountered an issue querying the database: ${e.toString()}", false);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.surface(isDark),
        foregroundColor: AppColors.textMain(isDark),
        elevation: 0,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: "Back to Dashboard",
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary(isDark), AppColors.indigo500],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        "Groq Enterprise AI Copilot",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textMain(isDark),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.emerald500.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          "Postgres Connected",
                          style: TextStyle(
                            color: AppColors.emerald500,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    "Ask natural questions about sales, inventory velocity, SKU valuations, or revenue.",
                    style: AppColors.muted(isDark).copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: "Clear chat",
              onPressed: () => setState(() => _messages.clear()),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              // Message Stream
              Expanded(
                child: _messages.isEmpty
                    ? _buildWelcomeState(isDark)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          return _buildChatBubble(_messages[index], isDark);
                        },
                      ),
              ),

              // Thinking State
              if (_isLoading)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Querying ERP database and synthesizing insights...",
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textMuted(isDark),
                        ),
                      ),
                    ],
                  ),
                ),

              // Input Bar
              _buildInputArea(isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeState(bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary(isDark).withValues(alpha: 0.15), AppColors.indigo500.withValues(alpha: 0.15)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.auto_awesome_rounded, size: 48, color: AppColors.primary(isDark)),
            ),
            const SizedBox(height: 20),
            Text(
              "How can I assist your business today?",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.textMain(isDark),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Tap any recommended prompt below or type your inquiry in natural language.",
              textAlign: TextAlign.center,
              style: AppColors.muted(isDark),
            ),
            const SizedBox(height: 28),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 3.2,
                ),
                itemCount: _suggestedPrompts.length,
                itemBuilder: (context, index) {
                  final prompt = _suggestedPrompts[index];
                  final IconData icon = prompt['icon'];
                  final Color color = prompt['color'];
                  final String text = prompt['text'];

                  return InkWell(
                    onTap: () => _handleQuery(text),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surface(isDark),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border(isDark)),
                        boxShadow: AppDesign.cardShadow(isDark),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(icon, size: 16, color: color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMain(isDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> msg, bool isDark) {
    final bool isUser = msg['isUser'] ?? false;
    final AiResponse? response = msg['response'];
    final String text = msg['text'] ?? '';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isUser
              ? AppColors.primary(isDark)
              : AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(18),
          border: isUser ? null : Border.all(color: AppColors.border(isDark)),
          boxShadow: AppDesign.cardShadow(isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isUser ? Icons.person_rounded : Icons.auto_awesome_rounded,
                  size: 14,
                  color: isUser ? Colors.white70 : AppColors.primary(isDark),
                ),
                const SizedBox(width: 6),
                Text(
                  isUser ? "You" : "AI Copilot",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isUser ? Colors.white70 : AppColors.primary(isDark),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              text,
              style: TextStyle(
                color: isUser ? Colors.white : AppColors.textMain(isDark),
                fontSize: 14,
                height: 1.45,
                fontWeight: isUser ? FontWeight.w500 : FontWeight.w600,
              ),
            ),
            if (!isUser && response != null && (response.context ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10.0),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    response.context!,
                    style: TextStyle(
                      color: AppColors.textMuted(isDark),
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            if (!isUser && response != null && response.data.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: response.visualType == 'chart'
                    ? _buildBarChart(response.data, isDark)
                    : _buildDataTable(response.data, isDark),
              ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildBarChart(List<dynamic> data, bool isDark) {
    try {
      final String labelKey = (data.first as Map).keys.firstWhere(
        (k) => k.toString().contains('name') || k.toString().contains('category') || k.toString().contains('date'),
        orElse: () => (data.first as Map).keys.first,
      );
      final String valueKey = (data.first as Map).keys.firstWhere(
        (k) => k.toString().contains('total') || k.toString().contains('qty') || k.toString().contains('amount') || k.toString().contains('count'),
        orElse: () => (data.first as Map).keys.last,
      );

      final List<BarChartGroupData> groups = [];
      for (int i = 0; i < data.length && i < 6; i++) {
        final double val = double.tryParse(data[i][valueKey].toString()) ?? 0;
        groups.add(
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: val,
                color: AppColors.primary(isDark),
                width: 18,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6)),
              ),
            ],
          ),
        );
      }

      return Container(
        height: 220,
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
                    if (label.length > 9) label = "${label.substring(0, 7)}...";
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600)),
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
    } catch (_) {
      return _buildDataTable(data, isDark);
    }
  }

  Widget _buildDataTable(List<dynamic> data, bool isDark) {
    if (data.isEmpty) return const SizedBox.shrink();
    final columns = (data.first as Map<String, dynamic>).keys.toList();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          ),
          headingTextStyle: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 10,
            color: AppColors.textMuted(isDark),
            letterSpacing: 0.5,
          ),
          columnSpacing: 18,
          columns: columns.map((col) => DataColumn(
            label: Text(col.toUpperCase()),
          )).toList(),
          rows: data.take(10).map((row) => DataRow(
            cells: columns.map((col) => DataCell(
              Text(
                row[col]?.toString() ?? '-',
                style: TextStyle(fontSize: 11, color: AppColors.textMain(isDark)),
              ),
            )).toList(),
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildInputArea(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        border: Border(top: BorderSide(color: AppColors.border(isDark))),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _queryController,
              maxLength: 500,
              style: TextStyle(color: AppColors.textMain(isDark), fontSize: 14),
              decoration: InputDecoration(
                hintText: "Ask anything about your business, stock or sales velocity...",
                prefixIcon: Icon(Icons.chat_bubble_outline_rounded, size: 20, color: AppColors.primary(isDark)),
                counterText: "",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.border(isDark)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onSubmitted: _handleQuery,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : () => _handleQuery(_queryController.text),
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text("Ask"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary(isDark),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

