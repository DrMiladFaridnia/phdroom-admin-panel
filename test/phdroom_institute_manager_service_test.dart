import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_admin_app/app/services/services/phdroom_institute_manager_service.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.response);
  final ResponseBody Function(RequestOptions) response;
  RequestOptions? seen;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
      Future<void>? cancelFuture) async {
    seen = options;
    return response(options);
  }
  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
    jsonEncode(body), status, headers: {Headers.contentTypeHeader:[Headers.jsonContentType]});

void main() {
  late Dio dio;
  late _Adapter adapter;
  PhdRoomInstituteManagerService service(ResponseBody Function(RequestOptions) response) {
    dio = Dio(BaseOptions(baseUrl: 'https://synthetic.invalid/'));
    adapter = _Adapter(response);
    dio.httpClientAdapter = adapter;
    return PhdRoomInstituteManagerService(dio: dio);
  }
  test('existing account uses single explicit appointment; never sends role or scope', () async {
    final s = service((_)=>_json({'success':true,'data':{'institute_id':42,'manager_id':7}}));
    expect(await s.assignExisting(instituteId:42,userId:7),7);
    expect(adapter.seen!.method,'POST');
    expect(adapter.seen!.path,'api/accounts/phdroom-institutes/42/manager/');
    expect(adapter.seen!.data,{'user_id':7});
    expect(adapter.seen!.queryParameters,isEmpty);
  });
  test('new account appointment includes only allowed identity fields', () async {
    final s=service((_)=>_json({'institute_id':42,'manager_id':8}));
    expect(await s.createAndAssign(instituteId:42,firstName:'Synthetic',lastName:'Manager',phone:'09000000000',nationalId:'0000000000'),8);
    expect(adapter.seen!.data,{'first_name':'Synthetic','last_name':'Manager','phone':'09000000000','national_id':'0000000000'});
  });
  test('mismatched receipt is rejected', () async {
    final s=service((_)=>_json({'institute_id':43,'manager_id':7}));
    await expectLater(s.assignExisting(instituteId:42,userId:7),throwsA(isA<PhdRoomManagerException>()));
  });
  test('403 is surfaced as failure, no fallback mutation', () async {
    final s=service((_)=>_json({'detail':'denied'},403));
    await expectLater(s.assignExisting(instituteId:42,userId:7),throwsA(isA<PhdRoomManagerException>()));
    expect(adapter.seen!.path,'api/accounts/phdroom-institutes/42/manager/');
  });
}
