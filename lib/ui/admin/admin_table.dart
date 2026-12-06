import 'package:flutter/material.dart';

/// Kolom tabel yang ikut menggeser ke samping.
class AdminColumn {
  const AdminColumn(this.label, this.width, {this.align = Alignment.centerLeft});

  final String label;
  final double width;
  final Alignment align;
}

/// Satu baris tabel: sel pertama (tetap di kiri) + sel lain (bisa digeser).
class AdminRow {
  const AdminRow({required this.first, required this.cells, this.onTap});

  final Widget first;
  final List<Widget> cells;
  final VoidCallback? onTap;
}

/// Tabel dengan kolom pertama menempel di kiri dan sisanya bisa digeser ke samping.
/// Seluruh baris bisa disentuh ([AdminRow.onTap]).
class AdminTable extends StatelessWidget {
  const AdminTable({
    super.key,
    required this.firstLabel,
    required this.firstWidth,
    required this.columns,
    required this.rows,
    this.rowHeight = 58,
  });

  final String firstLabel;
  final double firstWidth;
  final List<AdminColumn> columns;
  final List<AdminRow> rows;
  final double rowHeight;

  static const double _headerHeight = 38;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final line = scheme.outlineVariant.withValues(alpha: 0.5);
    final headBg = scheme.primary.withValues(alpha: 0.10);
    final headStyle =
        text.labelMedium?.copyWith(color: scheme.primary, fontWeight: FontWeight.w700);
    final scrollWidth = columns.fold<double>(0, (a, c) => a + c.width);

    Widget header(Widget child) => Container(
          height: _headerHeight,
          color: headBg,
          alignment: Alignment.centerLeft,
          child: child,
        );

    Widget cell(AdminRow r, Widget child) => InkWell(
          onTap: r.onTap,
          child: Container(
            height: rowHeight,
            decoration: BoxDecoration(border: Border(top: BorderSide(color: line))),
            child: child,
          ),
        );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // kolom tetap
          SizedBox(
            width: firstWidth,
            child: Column(
              children: [
                header(Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(firstLabel, style: headStyle),
                )),
                for (final r in rows)
                  cell(
                    r,
                    Padding(
                      padding: const EdgeInsets.only(left: 12, right: 6),
                      child: Align(alignment: Alignment.centerLeft, child: r.first),
                    ),
                  ),
              ],
            ),
          ),
          // kolom yang bisa digeser
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: scrollWidth,
                child: Column(
                  children: [
                    header(Row(
                      children: [
                        for (final c in columns)
                          SizedBox(
                            width: c.width,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              child: Align(
                                  alignment: c.align, child: Text(c.label, style: headStyle)),
                            ),
                          ),
                      ],
                    )),
                    for (final r in rows)
                      cell(
                        r,
                        Row(
                          children: [
                            for (var i = 0; i < columns.length; i++)
                              SizedBox(
                                width: columns[i].width,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Align(alignment: columns[i].align, child: r.cells[i]),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
