import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

import '../models/models.dart';
import '../models/order.dart';
import '../providers/auth_provider.dart';
import '../providers/catalog_sync_provider.dart';
import '../services/order_service.dart';
import '../services/product_service.dart';

enum _ChartRange { last7, last30, last90, all }

extension _ChartRangeX on _ChartRange {
  String get label {
    switch (this) {
      case _ChartRange.last7:
        return '7D';
      case _ChartRange.last30:
        return '30D';
      case _ChartRange.last90:
        return '90D';
      case _ChartRange.all:
        return 'All';
    }
  }

  int get days {
    switch (this) {
      case _ChartRange.last7:
        return 7;
      case _ChartRange.last30:
        return 30;
      case _ChartRange.last90:
        return 90;
      case _ChartRange.all:
        return 0;
    }
  }
}

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  static const routeName = '/admin/products';

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final ProductService _service = ProductService();
  final OrderService _orderService = OrderService();
  static const String _defaultImage =
      'https://picsum.photos/seed/local/600/600';

  List<Product> _products = const [];
  List<Category> _categories = const [];
  List<Order> _orders = const [];
  String _selectedCategoryId = '';
  int _currentPage = 0;
  static const int _pageSize = 6;
  _ChartRange _chartRange = _ChartRange.last30;
  bool _loading = true;
  Timer? _refreshTimer;

  List<Product> get _filteredProducts {
    if (_selectedCategoryId.isEmpty) return _products;
    return _products.where((p) => p.categoryId == _selectedCategoryId).toList();
  }

  int get _totalPages {
    final total = _filteredProducts.length;
    if (total == 0) return 1;
    return (total / _pageSize).ceil();
  }

  List<Product> get _pagedProducts {
    final filtered = _filteredProducts;
    final start = _currentPage * _pageSize;
    if (start >= filtered.length) return const [];
    final end = (start + _pageSize).clamp(0, filtered.length);
    return filtered.sublist(start, end);
  }

  List<double> get _revenueSeries {
    final filteredOrders = _ordersInRange;
    if (_chartRange == _ChartRange.all) {
      final byMonth = <String, double>{};
      for (final order in filteredOrders) {
        final key =
            '${order.createdAt.year.toString().padLeft(4, '0')}-${order.createdAt.month.toString().padLeft(2, '0')}';
        byMonth.update(
          key,
          (value) => value + order.total,
          ifAbsent: () => order.total,
        );
      }
      final keys = byMonth.keys.toList()..sort();
      final values = keys.map((k) => byMonth[k]!).toList();
      return values.isEmpty ? const [0] : values;
    }

    final days = _chartRange.days;
    final now = DateTime.now();
    final byDay = <String, double>{};
    for (final order in filteredOrders) {
      final key =
          '${order.createdAt.year.toString().padLeft(4, '0')}-${order.createdAt.month.toString().padLeft(2, '0')}-${order.createdAt.day.toString().padLeft(2, '0')}';
      byDay.update(
        key,
        (value) => value + order.total,
        ifAbsent: () => order.total,
      );
    }

    final series = <double>[];
    for (var i = days - 1; i >= 0; i--) {
      final d = now.subtract(Duration(days: i));
      final key =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      series.add(byDay[key] ?? 0);
    }
    return series;
  }

  List<_SalesMetric> get _salesMetrics {
    final byProduct = <String, int>{};
    for (final order in _ordersInRange) {
      for (final item in order.items) {
        byProduct.update(
          item.productId,
          (value) => value + item.qty,
          ifAbsent: () => item.qty,
        );
      }
    }

    final metrics = byProduct.entries.map((entry) {
      final product = _products
          .where((p) => p.id == entry.key)
          .cast<Product?>()
          .firstWhere((p) => p != null, orElse: () => null);
      return _SalesMetric(name: product?.name ?? entry.key, units: entry.value);
    }).toList();

    metrics.sort((a, b) => b.units.compareTo(a.units));
    return metrics.take(6).toList();
  }

  List<Order> get _ordersInRange {
    if (_orders.isEmpty) return const [];
    if (_chartRange == _ChartRange.all) {
      return List<Order>.from(_orders)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    }

    final days = _chartRange.days;
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days - 1));
    final filtered = _orders.where((o) => !o.createdAt.isBefore(start));
    return filtered.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _exportProductsToExcel() async {
    try {
      final workbook = xlsio.Workbook();
      final sheet = workbook.worksheets[0];
      sheet.name = 'Products';

      final headers = [
        'ID',
        'Name',
        'Category',
        'Price',
        'Stock',
        'Featured',
        'OnSale',
      ];
      for (var i = 0; i < headers.length; i++) {
        sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
      }

      for (var row = 0; row < _products.length; row++) {
        final p = _products[row];
        final rowIndex = row + 2;
        sheet.getRangeByIndex(rowIndex, 1).setText(p.id);
        sheet.getRangeByIndex(rowIndex, 2).setText(p.name);
        sheet.getRangeByIndex(rowIndex, 3).setText(_categoryName(p.categoryId));
        sheet.getRangeByIndex(rowIndex, 4).setNumber(p.price);
        sheet.getRangeByIndex(rowIndex, 5).setNumber(p.stock.toDouble());
        sheet.getRangeByIndex(rowIndex, 6).setText(p.isFeatured ? 'Yes' : 'No');
        sheet.getRangeByIndex(rowIndex, 7).setText(p.isOnSale ? 'Yes' : 'No');
      }

      sheet.autoFitColumn(1);
      sheet.autoFitColumn(2);
      sheet.autoFitColumn(3);
      sheet.autoFitColumn(4);
      sheet.autoFitColumn(5);
      sheet.autoFitColumn(6);
      sheet.autoFitColumn(7);

      final bytes = workbook.saveAsStream();
      workbook.dispose();

      final dir = await getApplicationDocumentsDirectory();
      final fileName = 'products_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Excel exported: ${file.path}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  Future<void> _exportOrdersToExcel() async {
    try {
      final workbook = xlsio.Workbook();
      final sheet = workbook.worksheets[0];
      sheet.name = 'Orders';

      const headers = [
        'Order ID',
        'Date',
        'Status',
        'Payment',
        'Items',
        'Total',
      ];
      for (var i = 0; i < headers.length; i++) {
        sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
      }

      final orders = _ordersInRange;
      for (var row = 0; row < orders.length; row++) {
        final order = orders[row];
        final rowIndex = row + 2;
        sheet.getRangeByIndex(rowIndex, 1).setText(order.id);
        sheet
            .getRangeByIndex(rowIndex, 2)
            .setText(order.createdAt.toIso8601String().split('T').first);
        sheet.getRangeByIndex(rowIndex, 3).setText(order.statusLabel);
        sheet.getRangeByIndex(rowIndex, 4).setText(order.paymentMethod ?? '-');
        sheet
            .getRangeByIndex(rowIndex, 5)
            .setNumber(order.items.length.toDouble());
        sheet.getRangeByIndex(rowIndex, 6).setNumber(order.total);
      }

      for (var c = 1; c <= headers.length; c++) {
        sheet.autoFitColumn(c);
      }

      final bytes = workbook.saveAsStream();
      workbook.dispose();

      final dir = await getApplicationDocumentsDirectory();
      final fileName = 'orders_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Orders exported: ${file.path}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Order export failed: $e')));
    }
  }

  Future<void> _downloadInvoicePdf(Order order) async {
    try {
      final doc = pw.Document();

      doc.addPage(
        pw.Page(
          build: (_) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'KH Store Invoice',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text('Invoice: ${order.displayId}'),
              pw.Text(
                'Date: ${order.createdAt.toIso8601String().split('T').first}',
              ),
              pw.Text('Status: ${order.statusLabel}'),
              pw.SizedBox(height: 14),
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                headers: const ['Item', 'Qty', 'Price', 'Subtotal'],
                data: order.items
                    .map(
                      (i) => [
                        i.name,
                        '${i.qty}',
                        '\$${i.price.toStringAsFixed(2)}',
                        '\$${(i.price * i.qty).toStringAsFixed(2)}',
                      ],
                    )
                    .toList(),
              ),
              pw.SizedBox(height: 12),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('Subtotal: \$${order.subtotal.toStringAsFixed(2)}'),
                    pw.Text('Shipping: \$${order.shipping.toStringAsFixed(2)}'),
                    pw.Text(
                      'Total: \$${order.total.toStringAsFixed(2)}',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

      final bytes = await doc.save();
      final dir = await getApplicationDocumentsDirectory();
      final fileName =
          'invoice_${order.id}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${dir.path}/$fileName');
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invoice PDF saved: ${file.path}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invoice export failed: $e')));
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _refreshLiveData();
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final products = await _service.getProducts(forceRefresh: true);
    final categories = await _service.getCategories();
    final orders = await _orderService.getMyOrders();

    if (!mounted) return;
    setState(() {
      _products = products;
      _categories = categories;
      _orders = orders;
      _currentPage = 0;
      _loading = false;
    });
  }

  Future<void> _refreshLiveData() async {
    if (!mounted) return;
    final products = await _service.getProducts(forceRefresh: true);
    final orders = await _orderService.getMyOrders();
    if (!mounted) return;
    setState(() {
      _products = products;
      _orders = orders;
      if (_currentPage >= _totalPages) {
        _currentPage = _totalPages - 1;
      }
      if (_currentPage < 0) _currentPage = 0;
    });
  }

  Future<void> _createProduct() async {
    final payload = await _openProductForm();
    if (payload == null) return;

    try {
      final created = await _service.createProduct(payload);
      await _load();
      if (!mounted) return;
      context.read<CatalogSyncProvider>().bump();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Added product: ${created.name}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to add product: $e')));
    }
  }

  Future<void> _editProduct(Product product) async {
    final payload = await _openProductForm(product: product);
    if (payload == null) return;

    try {
      final updated = await _service.updateProduct(payload);
      await _load();
      if (!mounted) return;
      context.read<CatalogSyncProvider>().bump();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Updated product: ${updated.name}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update product: $e')),
      );
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _service.deleteProduct(product.id);
      await _load();
      if (!mounted) return;
      context.read<CatalogSyncProvider>().bump();
      setState(() {
        if (_currentPage >= _totalPages) {
          _currentPage = _totalPages - 1;
        }
        if (_currentPage < 0) _currentPage = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted product: ${product.name}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete product: $e')),
      );
    }
  }

  Future<Product?> _openProductForm({Product? product}) async {
    return Navigator.of(context).push<Product>(
      MaterialPageRoute(
        builder: (_) => _ProductEditorScreen(
          product: product,
          categories: _categories,
          defaultImage: _defaultImage,
        ),
      ),
    );
  }

  String _categoryName(String id) {
    for (final c in _categories) {
      if (c.id == id) return c.name;
    }
    return 'General';
  }

  double get _totalRevenue {
    return _orders.fold(0, (sum, o) => sum + o.total);
  }

  int get _paidOrdersCount {
    return _orders
        .where(
          (o) =>
              o.status == OrderStatus.paid ||
              o.status == OrderStatus.delivered,
        )
        .length;
  }

  String _money(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Products')),
        body: const Center(
          child: Text('You do not have permission to access this page.'),
        ),
      );
    }

    final theme = Theme.of(context);
    final filtered = _filteredProducts;
    final pageItems = _pagedProducts;
    final lowStockCount = _products.where((e) => e.stock <= 12).length;

    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF3E5BFF), Color(0xFF7A2EFF)],
                          ),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Admin Panel',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Store Management',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Revenue Graph',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            children: _ChartRange.values
                                .map(
                                  (range) => ChoiceChip(
                                    label: Text(range.label),
                                    selected: _chartRange == range,
                                    onSelected: (_) =>
                                        setState(() => _chartRange = range),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 120,
                            child: _RevenueChart(values: _revenueSeries),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Product Sales Analytics',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Top products by sold units',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          if (_salesMetrics.isEmpty)
                            const Text('No sales data yet.')
                          else
                            ..._salesMetrics.map(
                              (metric) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _SalesBar(
                                  label: metric.name,
                                  value: metric.units,
                                  maxValue: _salesMetrics.first.units,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 2,
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.12,
                    children: [
                      _StatCard(
                        icon: Icons.attach_money_rounded,
                        iconColor: const Color(0xFF0B9E67),
                        label: 'Revenue',
                        value: '\$${_money(_totalRevenue)}',
                        delta: 'Live',
                        deltaColor: const Color(0xFF0B9E67),
                      ),
                      _StatCard(
                        icon: Icons.inventory_2_outlined,
                        iconColor: const Color(0xFF2563EB),
                        label: 'Products',
                        value: '${_products.length}',
                        delta: 'Live',
                        deltaColor: const Color(0xFF0B9E67),
                      ),
                      _StatCard(
                        icon: Icons.shopping_cart_outlined,
                        iconColor: const Color(0xFF7C3AED),
                        label: 'Orders',
                        value: '${_orders.length}',
                        delta: 'Paid $_paidOrdersCount',
                        deltaColor: const Color(0xFF0B9E67),
                      ),
                      _StatCard(
                        icon: Icons.error_outline_rounded,
                        iconColor: const Color(0xFFEA580C),
                        label: 'Low Stock',
                        value: '$lowStockCount',
                        delta: 'Alert',
                        deltaColor: const Color(0xFFEA580C),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Orders',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_ordersInRange.length} items (${_chartRange.label})',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _exportOrdersToExcel,
                                icon: const Icon(Icons.download_rounded),
                                label: const Text('Excel'),
                              ),
                            ],
                          ),
                        ),
                        if (_ordersInRange.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No orders in selected period.'),
                          )
                        else
                          ..._ordersInRange
                              .take(5)
                              .map(
                                (order) => ListTile(
                                  title: Text(order.displayId),
                                  subtitle: Text(
                                    '${order.statusLabel} • ${order.createdAt.toIso8601String().split('T').first}',
                                  ),
                                  trailing: TextButton.icon(
                                    onPressed: () => _downloadInvoicePdf(order),
                                    icon: const Icon(
                                      Icons.picture_as_pdf_rounded,
                                    ),
                                    label: const Text('Invoice'),
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 10, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Products',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${filtered.length} items',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: _selectedCategoryId,
                                  isDense: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Category',
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem<String>(
                                      value: '',
                                      child: Text('All'),
                                    ),
                                    ..._categories.map(
                                      (c) => DropdownMenuItem<String>(
                                        value: c.id,
                                        child: Text(c.name),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _selectedCategoryId = value;
                                      _currentPage = 0;
                                    });
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: _exportProductsToExcel,
                                icon: const Icon(Icons.download_rounded),
                                label: const Text('Excel'),
                              ),
                              const SizedBox(width: 8),
                              FilledButton(
                                onPressed: _createProduct,
                                style: FilledButton.styleFrom(
                                  shape: const CircleBorder(),
                                  padding: const EdgeInsets.all(12),
                                ),
                                child: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                        ),
                        if (filtered.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('No products found.'),
                          )
                        else
                          ...pageItems.map(
                            (item) => _ProductTile(
                              product: item,
                              categoryName: _categoryName(item.categoryId),
                              onEdit: () => _editProduct(item),
                              onDelete: () => _deleteProduct(item),
                            ),
                          ),
                        if (filtered.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: Row(
                              children: [
                                Text(
                                  'Page ${_currentPage + 1} of $_totalPages',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const Spacer(),
                                OutlinedButton(
                                  onPressed: _currentPage > 0
                                      ? () => setState(() => _currentPage--)
                                      : null,
                                  child: const Text('Prev'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: _currentPage < _totalPages - 1
                                      ? () => setState(() => _currentPage++)
                                      : null,
                                  child: const Text('Next'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.delta,
    required this.deltaColor,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String delta;
  final Color deltaColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const Spacer(),
            Text(label, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              delta,
              style: theme.textTheme.bodySmall?.copyWith(
                color: deltaColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RevenueChart extends StatelessWidget {
  const _RevenueChart({required this.values});

  final List<double> values;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomPaint(
      painter: _RevenueChartPainter(
        values: values,
        lineColor: theme.colorScheme.primary,
        gridColor: theme.colorScheme.outlineVariant,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _RevenueChartPainter extends CustomPainter {
  _RevenueChartPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
  });

  final List<double> values;
  final Color lineColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final safeValues = values.isEmpty ? const [0.0] : values;
    final minValue = safeValues.reduce((a, b) => a < b ? a : b);
    final maxValue = safeValues.reduce((a, b) => a > b ? a : b);
    final range = (maxValue - minValue).abs() < 0.0001
        ? 1.0
        : (maxValue - minValue);

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final points = <Offset>[];
    for (var i = 0; i < safeValues.length; i++) {
      final x = safeValues.length == 1
          ? size.width / 2
          : i * (size.width / (safeValues.length - 1));
      final normalized = (safeValues[i] - minValue) / range;
      final y = size.height - (normalized * (size.height - 8)) - 4;
      points.add(Offset(x, y));
    }

    final path = Path();
    for (var i = 0; i < points.length; i++) {
      if (i == 0) {
        path.moveTo(points[i].dx, points[i].dy);
      } else {
        final prev = points[i - 1];
        final curr = points[i];
        final controlX = (prev.dx + curr.dx) / 2;
        path.cubicTo(controlX, prev.dy, controlX, curr.dy, curr.dx, curr.dy);
      }
    }

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = lineColor;
    for (final p in points) {
      canvas.drawCircle(p, 3.2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}

class _SalesMetric {
  const _SalesMetric({required this.name, required this.units});

  final String name;
  final int units;
}

class _SalesBar extends StatelessWidget {
  const _SalesBar({
    required this.label,
    required this.value,
    required this.maxValue,
  });

  final String label;
  final int value;
  final int maxValue;

  @override
  Widget build(BuildContext context) {
    final ratio = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$value units',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: ratio,
            backgroundColor: theme.colorScheme.outlineVariant.withValues(
              alpha: 0.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.categoryName,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final String categoryName;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isLowStock = product.stock <= 12;
    final theme = Theme.of(context);
    final uri = Uri.tryParse(product.imageUrl);
    final hasNetworkImage =
        uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    final hasLocalImage =
        product.imageUrl.trim().isNotEmpty && !hasNetworkImage;

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: hasNetworkImage
                  ? Image.network(
                      product.imageUrl,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 56,
                        height: 56,
                        color: const Color(0xFFE5E7EB),
                      ),
                    )
                  : hasLocalImage
                  ? Image.file(
                      File(product.imageUrl),
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 56,
                        height: 56,
                        color: const Color(0xFFE5E7EB),
                      ),
                    )
                  : Container(
                      width: 56,
                      height: 56,
                      color: const Color(0xFFE5E7EB),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$categoryName  •  ${product.stock} units',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isLowStock
                          ? const Color(0xFFFFEDD5)
                          : const Color(0xFFD1FAE5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isLowStock ? 'Low Stock' : 'In Stock',
                      style: TextStyle(
                        color: isLowStock
                            ? const Color(0xFFEA580C)
                            : const Color(0xFF047857),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${product.price.toStringAsFixed(2)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filledTonal(
                      onPressed: onEdit,
                      style: IconButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      onPressed: onDelete,
                      style: IconButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: const Color(0xFFDC2626),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductEditorScreen extends StatefulWidget {
  const _ProductEditorScreen({
    required this.product,
    required this.categories,
    required this.defaultImage,
  });

  final Product? product;
  final List<Category> categories;
  final String defaultImage;

  @override
  State<_ProductEditorScreen> createState() => _ProductEditorScreenState();
}

class _ProductEditorScreenState extends State<_ProductEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _description;
  late final TextEditingController _imageUrl;

  late String _selectedCategory;
  late bool _isFeatured;
  late bool _isOnSale;
  XFile? _pickedImage;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _name = TextEditingController(text: product?.name ?? '');
    _price = TextEditingController(
      text: product == null ? '' : product.price.toStringAsFixed(2),
    );
    _stock = TextEditingController(
      text: product == null ? '0' : product.stock.toString(),
    );
    _description = TextEditingController(text: product?.description ?? '');
    _imageUrl = TextEditingController(text: product?.imageUrl ?? '');
    _selectedCategory =
        product?.categoryId ??
        (widget.categories.isEmpty ? '' : widget.categories.first.id);
    _isFeatured = product?.isFeatured ?? false;
    _isOnSale = product?.isOnSale ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _stock.dispose();
    _description.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  double? _parsePriceInput(String? raw) {
    final source = (raw ?? '').trim();
    if (source.isEmpty) return null;
    var cleaned = source
        .replaceAll(',', '.')
        .replaceAll(RegExp(r'[^0-9.]'), '');
    if (cleaned.isEmpty) return null;
    final firstDot = cleaned.indexOf('.');
    if (firstDot != -1) {
      cleaned =
          '${cleaned.substring(0, firstDot + 1)}${cleaned.substring(firstDot + 1).replaceAll('.', '')}';
    }
    return double.tryParse(cleaned);
  }

  int? _parseStockInput(String? raw) {
    final cleaned = (raw ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  String _normalizeImageUrl(String raw) {
    final input = raw.trim();
    if (input.isEmpty) return widget.defaultImage;
    final uri = Uri.tryParse(input);
    final isHttp =
        uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https');
    if (isHttp) return input;
    if (File(input).existsSync()) return input;
    return widget.defaultImage;
  }

  Future<void> _pickImage() async {
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 2000,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _pickedImage = picked;
      _imageUrl.text = picked.path;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final parsedPrice = _parsePriceInput(_price.text);
    final parsedStock = _parseStockInput(_stock.text);
    if (parsedPrice == null || parsedStock == null) return;

    final categoryId = _selectedCategory.isEmpty && widget.categories.isNotEmpty
        ? widget.categories.first.id
        : _selectedCategory;

    final source = widget.product;
    final product = Product(
      id: source?.id ?? '',
      name: _name.text.trim(),
      price: parsedPrice,
      imageUrl: _normalizeImageUrl(_imageUrl.text),
      categoryId: categoryId,
      description: _description.text.trim(),
      stock: parsedStock,
      rating: source?.rating ?? 0,
      colors: source?.colors ?? const ['Black'],
      sizes: source?.sizes ?? const ['M'],
      isFeatured: _isFeatured,
      isOnSale: _isOnSale,
    );

    Navigator.pop(context, product);
  }

  Widget _section({required Widget child}) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  Widget _buildImagePreview() {
    if (_pickedImage != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(_pickedImage!.path),
          width: 82,
          height: 82,
          fit: BoxFit.cover,
        ),
      );
    }

    final input = _imageUrl.text.trim();
    final uri = Uri.tryParse(input);
    final isHttp =
        uri != null &&
        uri.hasScheme &&
        (uri.scheme == 'http' || uri.scheme == 'https');

    if (isHttp) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          input,
          width: 82,
          height: 82,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.add_a_photo_outlined, size: 34),
        ),
      );
    }

    if (input.isNotEmpty && File(input).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(input),
          width: 82,
          height: 82,
          fit: BoxFit.cover,
        ),
      );
    }

    return const Icon(Icons.add_a_photo_outlined, size: 34);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.product != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isEdit ? 'Edit Product' : 'Add Product'),
            Text(
              isEdit ? 'Update product details' : 'Create new product',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Product Image',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: _pickImage,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        children: [
                          _buildImagePreview(),
                          const SizedBox(height: 8),
                          const Text('Upload Image'),
                          const SizedBox(height: 2),
                          Text(
                            'Tap to browse files',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Product Name *',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                      hintText: 'Enter product name',
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Required'
                        : null,
                  ),
                ],
              ),
            ),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Price *',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.attach_money_rounded),
                      hintText: '0.00',
                    ),
                    validator: (value) {
                      final parsed = _parsePriceInput(value);
                      if (parsed == null || parsed < 0) {
                        return 'Invalid price';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Category',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory.isEmpty
                        ? null
                        : _selectedCategory,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.sell_outlined),
                    ),
                    items: widget.categories
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _selectedCategory = value);
                    },
                  ),
                ],
              ),
            ),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Description *',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _description,
                    minLines: 4,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.description_outlined),
                      hintText: 'Describe your product...',
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Required'
                        : null,
                  ),
                ],
              ),
            ),
            _section(
              child: TextFormField(
                controller: _stock,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stock *',
                  prefixIcon: Icon(Icons.layers_outlined),
                ),
                validator: (value) {
                  final parsed = _parseStockInput(value);
                  if (parsed == null || parsed < 0) return 'Invalid stock';
                  return null;
                },
              ),
            ),
            _section(
              child: TextFormField(
                controller: _imageUrl,
                decoration: const InputDecoration(
                  labelText: 'Image URL (optional)',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
            ),
            Card(
              child: SwitchListTile(
                value: _isFeatured,
                onChanged: (v) => setState(() => _isFeatured = v),
                title: const Text('Featured'),
                subtitle: const Text('Show on homepage'),
                secondary: const Icon(Icons.star_outline_rounded),
              ),
            ),
            Card(
              child: SwitchListTile(
                value: _isOnSale,
                onChanged: (v) => setState(() => _isOnSale = v),
                title: const Text('On Sale'),
                subtitle: const Text('Show discount badge'),
                secondary: const Icon(Icons.percent_rounded),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _save,
                  child: const Text('Save Product'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
