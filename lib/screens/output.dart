import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:html' as html;

class OutputPage extends StatelessWidget {
  final Map<String, dynamic> result;

  const OutputPage({super.key, required this.result});

  static final GlobalKey _techStackKey = GlobalKey();
  static final GlobalKey _implementationKey = GlobalKey();

  Future<void> _downloadWidget(GlobalKey key, String filename) async {
    try {
      RenderRepaintBoundary boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final blob = html.Blob([pngBytes], 'image/png');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement(href: url)
        ..setAttribute('download', filename)
        ..click();
      html.Url.revokeObjectUrl(url);

      ScaffoldMessenger.of(key.currentContext!).showSnackBar(
        SnackBar(
          content: Text('Download started'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(key.currentContext!).showSnackBar(
        SnackBar(
          content: Text('Download failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDetailDialog(
    BuildContext context,
    String title,
    Widget content, {
    GlobalKey? captureKey,
    String? downloadFilename,
  }) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Row(
                      children: [
                        if (captureKey != null && downloadFilename != null)
                          ElevatedButton.icon(
                            onPressed: () =>
                                _downloadWidget(captureKey, downloadFilename),
                            icon: Icon(Icons.download, size: 18),
                            label: Text('Download'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                            ),
                          ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: content,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Compact Main grid item with concise preview text but unchanged padding to keep harmonious with the inside container UI
  Widget _buildGridItem({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String description,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      splashColor: color.withOpacity(0.2),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: color.withOpacity(0.8), width: 1.8),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.15),
              blurRadius: 10,
              offset: Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with icon and title
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.6),
                        blurRadius: 7,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Icon(icon, color: Colors.white, size: 26),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Description snippet
            Text(
              description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.grey.shade800,
                height: 1.5,
              ),
            ),
            Spacer(),
            // View details button styled similarly to original
            Align(
              alignment: Alignment.bottomRight,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  border: Border.all(color: color, width: 1.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'VIEW DETAILS',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Retain all original inside container UI functions unchanged from your code:

  Widget _buildRefinedContent() {
    final refined = result['refined'] ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildInfoCard(
          'Problem',
          refined['problem'] ?? 'Not available',
          Icons.report_problem,
          Colors.red,
        ),
        _buildInfoCard(
          'Solution',
          refined['solution'] ?? 'Not available',
          Icons.lightbulb,
          Colors.orange,
        ),
        _buildInfoCard(
          'Target Audience',
          refined['target_audience'] ?? 'Not available',
          Icons.people,
          Colors.blue,
        ),
        _buildInfoCard(
          'Why Now',
          refined['why_now'] ?? 'Not available',
          Icons.trending_up,
          Colors.green,
        ),
      ],
    );
  }

  Widget _buildInfoCard(
    String title,
    String content,
    IconData icon,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color,
              border: Border(bottom: BorderSide(color: color, width: 1)),
            ),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              content,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: Colors.grey.shade700,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMVPContent() {
    final mvpFlow = result['mvp']?['mvp_flow'] as List<dynamic>? ?? [];

    return Column(
      children: mvpFlow.map((step) {
        final index = mvpFlow.indexOf(step);
        final isLast = index == mvpFlow.length - 1;

        return Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.blue, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      border: Border(
                        right: BorderSide(color: Colors.blue, width: 2),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${step['step'] ?? index + 1}',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step['feature'] ?? 'Feature ${index + 1}',
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            step['description'] ?? 'No description available',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isLast)
              Container(
                width: 4,
                height: 20,
                color: Colors.blue,
                margin: const EdgeInsets.symmetric(vertical: 8),
              ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildTechStackFlowchart() {
    final techStack = result['tech_stack']?['tech_stack'];

    if (techStack == null) {
      return Container(
        padding: const EdgeInsets.all(32),
        child: Text(
          'No tech stack data available',
          style: GoogleFonts.inter(fontSize: 16, color: Colors.grey.shade600),
        ),
      );
    }

    return RepaintBoundary(
      key: _techStackKey,
      child: Container(
        padding: const EdgeInsets.all(24),
        color: Colors.white,
        child: Column(
          children: [
            // Title
            Text(
              'Technology Architecture',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 32),

            // Flow diagram
            Row(
              children: [
                // Frontend
                Expanded(
                  child: _buildTechBox(
                    'Frontend',
                    techStack['frontend'] ?? 'Not specified',
                    Icons.web,
                    Colors.blue,
                  ),
                ),
                _buildFlowArrow(),
                // Backend
                Expanded(
                  child: _buildTechBox(
                    'Backend',
                    techStack['backend'] ?? 'Not specified',
                    Icons.dns,
                    Colors.green,
                  ),
                ),
                _buildFlowArrow(),
                // Database
                Expanded(
                  child: _buildTechBox(
                    'Database',
                    techStack['database'] ?? 'Not specified',
                    Icons.storage,
                    Colors.orange,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Cloud and Additional tools
            Row(
              children: [
                Expanded(
                  child: _buildTechBox(
                    'Cloud Platform',
                    techStack['cloud'] ?? 'Not specified',
                    Icons.cloud,
                    Colors.purple,
                  ),
                ),
                if (techStack['other'] != null &&
                    techStack['other'].isNotEmpty) ...[
                  const SizedBox(width: 16),
                  Expanded(child: _buildAdditionalToolsBox(techStack['other'])),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTechBox(String title, String tech, IconData icon, Color color) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: color, width: 3),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color,
              border: Border(bottom: BorderSide(color: color, width: 2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  tech,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalToolsBox(List tools) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade600, width: 3),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade600,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade600, width: 2),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.build, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Additional Tools',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SingleChildScrollView(
                child: Column(
                  children: tools
                      .map(
                        (tool) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Text(
                            '• ${tool.toString()}',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlowArrow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Icon(Icons.arrow_forward, color: Colors.grey.shade600, size: 24),
    );
  }

  Widget _buildImplementationFlowchart() {
    final implementationPlan =
        result['tech_stack']?['implementation_plan'] as List<dynamic>? ?? [];

    return RepaintBoundary(
      key: _implementationKey,
      child: Container(
        padding: const EdgeInsets.all(24),
        color: Colors.white,
        child: Column(
          children: [
            Text(
              'Implementation Roadmap',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 32),

            ...implementationPlan.asMap().entries.map((entry) {
              final index = entry.key;
              final phase = entry.value;
              final isLast = index == implementationPlan.length - 1;

              return Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Phase number circle
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.green.shade600,
                          border: Border.all(
                            color: Colors.green.shade800,
                            width: 3,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${phase['step'] ?? index + 1}',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 20),

                      // Content box
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(top: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: Colors.green.shade600,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade600,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.green.shade600,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  phase['title'] ?? 'Implementation Step',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      phase['description'] ??
                                          'No description available',
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: Colors.grey.shade700,
                                        height: 1.5,
                                      ),
                                    ),
                                    if (phase['tasks'] != null) ...[
                                      const SizedBox(height: 12),
                                      ...((phase['tasks'] as List).map(
                                        (task) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 4,
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                margin: const EdgeInsets.only(
                                                  top: 6,
                                                ),
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: Colors.green.shade600,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  task,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 13,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!isLast)
                    Container(
                      margin: const EdgeInsets.only(
                        left: 29,
                        top: 8,
                        bottom: 8,
                      ),
                      width: 2,
                      height: 30,
                      color: Colors.green.shade400,
                    ),
                ],
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  // Updated main grid UI: smaller, concise, no scrolling, fits 4 small containers in view with spacing.
  Widget _buildMainGrid(BuildContext context) {
    final size = MediaQuery.of(context).size;
    double padding = 18;
    double itemWidth =
        (size.width - (padding * 3)) /
        2; // 2 col grid with padding between and sides
    double itemHeight = 180;

    return SizedBox(
      height: itemHeight * 2 + padding,
      child: GridView.count(
        physics: NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        crossAxisSpacing: padding,
        mainAxisSpacing: padding,
        childAspectRatio: itemWidth / itemHeight,
        children: [
          _buildGridItem(
            title: 'PROBLEM & SOLUTION',
            icon: Icons.lightbulb_outline,
            color: Colors.red.shade600,
            description:
                'Comprehensive problem analysis and solution breakdown with target audience insights',
            onTap: () => _showDetailDialog(
              context,
              'Problem & Solution Analysis',
              _buildRefinedContent(),
            ),
          ),
          _buildGridItem(
            title: 'MVP FLOW',
            icon: Icons.timeline,
            color: Colors.blue.shade600,
            description:
                'Step-by-step MVP development roadmap with feature prioritization',
            onTap: () => _showDetailDialog(
              context,
              'MVP Development Flow',
              _buildMVPContent(),
            ),
          ),
          _buildGridItem(
            title: 'TECH STACK',
            icon: Icons.settings_input_component,
            color: Colors.purple.shade600,
            description:
                'Interactive technology architecture diagram with downloadable flowchart',
            onTap: () => _showDetailDialog(
              context,
              'Technology Stack Architecture',
              _buildTechStackFlowchart(),
              captureKey: _techStackKey,
              downloadFilename: 'tech_stack_flowchart.png',
            ),
          ),
          _buildGridItem(
            title: 'IMPLEMENTATION',
            icon: Icons.schedule,
            color: Colors.green.shade600,
            description:
                'Detailed implementation roadmap with timeline and downloadable chart',
            onTap: () => _showDetailDialog(
              context,
              'Implementation Roadmap',
              _buildImplementationFlowchart(),
              captureKey: _implementationKey,
              downloadFilename: 'implementation_roadmap.png',
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text(
          'ARCHITECTURE BLUEPRINT',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: Colors.grey.shade900,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: Colors.grey.shade700, width: 2),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Success Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade600,
                border: Border.all(color: Colors.green.shade800, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: Colors.green.shade800,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.check_circle,
                      color: Colors.green.shade600,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BLUEPRINT GENERATED SUCCESSFULLY',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Click on any section below to view detailed analysis and downloadable charts',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: Colors.white.withOpacity(0.9),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildMainGrid(context),
          ],
        ),
      ),
    );
  }
}
