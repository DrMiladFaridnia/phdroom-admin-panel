// Public fill for a shared form token. No login, no raw ids or JSON.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:form_builder/form_builder.dart';

import 'package:smart_admin_app/shared/_host/app/core/app_config/app_config.dart';
import 'package:smart_admin_app/shared/_host/app/core/theme/theme.dart';
import 'package:smart_admin_app/shared/dialogs/dialog_kit/dialog_kit.dart';
import 'package:smart_admin_app/shared/form_builder/pages/form_builder_field_widgets.dart';

class FormBuilderPublicFillView extends StatefulWidget {
  const FormBuilderPublicFillView({
    super.key,
    required this.token,
    this.subjectType,
    this.subjectId,
  });

  final String token;
  final String? subjectType;
  final String? subjectId;

  @override
  State<FormBuilderPublicFillView> createState() =>
      _FormBuilderPublicFillViewState();
}

class _FormBuilderPublicFillViewState extends State<FormBuilderPublicFillView> {
  late final Dio _dio;
  late final FormBuilderRepository _repo;
  bool _loading = true;
  bool _busy = false;
  bool _done = false;
  String? _error;
  PublicFormData? _form;
  final Map<String, dynamic> _answers = {};

  @override
  void initState() {
    super.initState();
    final base = AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
    _dio = Dio(
      BaseOptions(
        baseUrl: '$base/',
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 45),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
    _repo = FormBuilderApiRepository(_dio);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _dio.close();
    super.dispose();
  }

  String _message(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final msg = '${data['message'] ?? ''}'.trim();
        if (msg.isNotEmpty) return msg;
      }
    }
    return 'خطا در دریافت فرم';
  }

  Future<void> _load() async {
    final token = widget.token.trim();
    if (token.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'لینک فرم معتبر نیست';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final form = await _repo.fetchPublicForm(token);
      if (!mounted) return;
      setState(() {
        _form = form;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _message(error);
      });
    }
  }

  Future<void> _submit() async {
    final form = _form;
    if (form == null || _busy) return;
    final missing = formBuilderMissingRequired(
      FormSchemaCodec.rawFields(form.schema),
      _answers,
    );
    if (missing != null) {
      setState(() => _error = missing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repo.submitPublicForm(
        widget.token.trim(),
        Map<String, dynamic>.from(_answers),
        subjectType: (widget.subjectType ?? '').trim().isEmpty
            ? 'anonymous'
            : widget.subjectType!.trim(),
        subjectId: (widget.subjectId ?? '').trim().isEmpty
            ? null
            : widget.subjectId!.trim(),
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _message(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final form = _form;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: context.surface,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _loading
                    ? const CircularProgressIndicator()
                    : _done
                        ? FormBuilderWizardCard(
                            title: 'ثبت شد',
                            subtitle: form?.titleFa ?? '',
                            child: const Text(
                              'پاسخ شما ثبت شد. سپاس از همراهی شما.',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : form == null
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _error ?? 'فرم در دسترس نیست',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  KitPrimaryButton(
                                    label: 'تلاش دوباره',
                                    icon: Icons.refresh_rounded,
                                    onPressed: _load,
                                  ),
                                ],
                              )
                            : SingleChildScrollView(
                                child: FormBuilderWizardCard(
                                  title: form.titleFa,
                                  subtitle: () {
                                    final desc =
                                        '${form.schema['description'] ?? ''}'.trim();
                                    return desc.isEmpty
                                        ? 'هر پرسش را جدا پاسخ دهید'
                                        : desc;
                                  }(),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (_error != null && _error!.isNotEmpty) ...[
                                        Text(
                                          _error!,
                                          style: TextStyle(
                                            fontFamily: 'Vazirmatn',
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: context.error,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                      ],
                                      FormBuilderPathWizard(
                                        fields: FormSchemaCodec.rawFields(form.schema),
                                        answers: _answers,
                                        submitting: _busy,
                                        onChanged: () {
                                          if (_error != null) {
                                            setState(() => _error = null);
                                          }
                                        },
                                        onSubmit: _submit,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
