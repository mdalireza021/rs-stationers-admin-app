import '../../../../core/result.dart';
import '../entities/shipping_district.dart';
import '../entities/shipping_method.dart';
import '../repositories/shipping_repository.dart';

class GetShippingMethodsUseCase implements UseCase<List<ShippingMethod>, bool> {
  GetShippingMethodsUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<List<ShippingMethod>>> call(bool includeArchived) =>
      _repo.getMethods(includeArchived: includeArchived);
}

class GetShippingMethodUseCase implements UseCase<ShippingMethod, int> {
  GetShippingMethodUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<ShippingMethod>> call(int id) => _repo.getMethod(id);
}

class SaveShippingMethodParams {
  /// A new method, which needs its charge.
  const SaveShippingMethodParams.create(this.input, double this.charge)
    : id = null;

  const SaveShippingMethodParams.update(int this.id, this.input)
    : charge = null;

  final int? id;
  final ShippingMethodInput input;
  final double? charge;
}

class SaveShippingMethodUseCase
    implements UseCase<ShippingMethod, SaveShippingMethodParams> {
  SaveShippingMethodUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<ShippingMethod>> call(SaveShippingMethodParams p) =>
      p.id == null
      ? _repo.createMethod(p.input, p.charge!)
      : _repo.updateMethod(p.id!, p.input);
}

class SetShippingMethodActiveUseCase
    implements UseCase<ShippingMethod, (int, bool)> {
  SetShippingMethodActiveUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<ShippingMethod>> call((int, bool) p) =>
      _repo.setActive(p.$1, p.$2);
}

class ChangeChargeParams {
  const ChangeChargeParams({
    required this.methodId,
    required this.charge,
    required this.expectedPriceVersion,
  });
  final int methodId;
  final double charge;

  /// The version the admin was looking at.
  final int expectedPriceVersion;
}

class ChangeChargeUseCase implements UseCase<void, ChangeChargeParams> {
  ChangeChargeUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<void>> call(ChangeChargeParams p) => _repo.changeCharge(
    p.methodId,
    p.charge,
    expectedPriceVersion: p.expectedPriceVersion,
  );
}

class GetPriceHistoryUseCase implements UseCase<List<PriceChange>, int> {
  GetPriceHistoryUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<List<PriceChange>>> call(int methodId) =>
      _repo.getPriceHistory(methodId);
}

class ArchiveShippingMethodUseCase implements UseCase<void, int> {
  ArchiveShippingMethodUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.archiveMethod(id);
}

/// The parameter asks for the districts without a method only.
class GetShippingDistrictsUseCase
    implements UseCase<List<ShippingDistrict>, bool> {
  GetShippingDistrictsUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<List<ShippingDistrict>>> call(bool unmappedOnly) =>
      _repo.getDistricts(unmappedOnly: unmappedOnly);
}

class AssignDistrictsParams {
  const AssignDistrictsParams(this.methodId, this.districtIds);
  final int methodId;
  final List<int> districtIds;
}

/// The server takes 500 districts at a time, so larger selections go in
/// several calls. It stops at the first failure; repeating is safe.
class AssignDistrictsUseCase implements UseCase<void, AssignDistrictsParams> {
  AssignDistrictsUseCase(this._repo);
  final ShippingRepository _repo;

  static const maxPerCall = 500;

  @override
  Future<Result<void>> call(AssignDistrictsParams p) async {
    final ids = p.districtIds.toSet().toList();
    for (var i = 0; i < ids.length; i += maxPerCall) {
      final end = i + maxPerCall > ids.length ? ids.length : i + maxPerCall;
      final r = await _repo.assignDistricts(p.methodId, ids.sublist(i, end));
      if (r is Err<void>) return r;
    }
    return const Ok(null);
  }
}

class RemoveDistrictMethodUseCase implements UseCase<void, int> {
  RemoveDistrictMethodUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<void>> call(int districtId) => _repo.removeDistrict(districtId);
}
