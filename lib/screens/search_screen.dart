import 'package:flutter/material.dart';

import '../controllers/mosque_search_controller.dart';
import '../models/mosque_model.dart';
import '../widgets/search_result_card.dart';
import '../widgets/app_brand_header.dart';
import 'mosque_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final MosqueSearchController _searchController;
  final TextEditingController _textController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchController = MosqueSearchController()..loadMosques();
  }

  @override
  void dispose() {
    _textController.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _textController.clear();
    _searchController.clear();
    _searchFocusNode.requestFocus();
  }

  void _openMosque(MosqueModel mosque) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MosqueDetailScreen(mosque: mosque)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _searchController,
          builder: (context, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SearchHeader(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                _SearchField(
                  controller: _textController,
                  focusNode: _searchFocusNode,
                  hasQuery: _searchController.hasQuery,
                  onChanged: _searchController.search,
                  onClear: _clearSearch,
                ),
                const SizedBox(height: 18),
                _ResultsSummary(
                  hasQuery: _searchController.hasQuery,
                  resultCount: _searchController.results.length,
                  isLoading: _searchController.isLoading,
                ),
                const SizedBox(height: 12),
                Expanded(child: _buildContent()),
                      ],
                    ),
                  ),
                ),
              ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_searchController.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_searchController.errorMessage != null) {
      return _MessageState(
        icon: Icons.cloud_off_outlined,
        title: _searchController.errorMessage!,
        actionLabel: 'Try again',
        onAction: _searchController.loadMosques,
      );
    }
    if (_searchController.results.isEmpty) {
      return _MessageState(
        icon: _searchController.hasQuery
            ? Icons.search_off_rounded
            : Icons.mosque_outlined,
        title: _searchController.hasQuery
            ? 'No mosques match "${_searchController.query.trim()}".'
            : 'No mosques are available yet.',
        subtitle: _searchController.hasQuery
            ? 'Try a different mosque name or location.'
            : 'Please check back shortly.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 20),
      itemCount: _searchController.results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final mosque = _searchController.results[index];
        return SearchResultCard(mosque: mosque, onTap: () => _openMosque(mosque));
      },
    );
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Column(
          children: [
            Align(alignment: Alignment.centerRight, child: AppLogoMark(height: 40)),
            SizedBox(height: 8),
            Text('Find A Mosque',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          ],
        ),
      );
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search by mosque name, city or keyword',
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF527B60)),
          suffixIcon: hasQuery
              ? IconButton(
                  tooltip: 'Clear search',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          filled: true,
          fillColor: const Color(0xFFF4F7F3),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF6E9B79), width: 1.5),
          ),
        ),
      );
}

class _ResultsSummary extends StatelessWidget {
  const _ResultsSummary({
    required this.hasQuery,
    required this.resultCount,
    required this.isLoading,
  });

  final bool hasQuery;
  final int resultCount;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const SizedBox(height: 21);
    final text = hasQuery
        ? '$resultCount ${resultCount == 1 ? 'result' : 'results'} found'
        : 'All mosques';
    return Text(text,
        style: const TextStyle(
            color: Color(0xFF527B60), fontSize: 14, fontWeight: FontWeight.w700));
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 54, color: const Color(0xFF92A89A)),
              const SizedBox(height: 16),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFF274A33), fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 7),
                Text(subtitle!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF718076))),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 14),
                TextButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      );
}
