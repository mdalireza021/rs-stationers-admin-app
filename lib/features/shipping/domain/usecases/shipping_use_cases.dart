import '../../../../core/result.dart';
import '../entities/shipping_method.dart';
import '../entities/shipping_rate.dart';
import '../repositories/shipping_repository.dart';

class SaveShippingMethodParams {
  const SaveShippingMethodParams(this.input, {this.id});
  final int? id;
  final ShippingMethodInput input;
}

class SaveShippingMethodUseCase
    implements UseCase<ShippingMethod, SaveShippingMethodParams> {
  SaveShippingMethodUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<ShippingMethod>> call(SaveShippingMethodParams p) =>
      _repo.saveMethod(p.id, p.input);
}

class DeleteShippingMethodUseCase implements UseCase<void, int> {
  DeleteShippingMethodUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteMethod(id);
}

/// Every charge of a method, ready to look up by place.
class GetChargeTableUseCase implements UseCase<ChargeTable, int> {
  GetChargeTableUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<ChargeTable>> call(int methodId) async =>
      switch (await _repo.getRates(methodId)) {
        Ok(:final value) => Ok(ChargeTable(value)),
        Err(:final failure) => Err(failure),
      };
}

/// The charge for one place. [existing] is the place's current charge, if
/// any: it is replaced rather than created again (which the server refuses).
class SaveChargeParams {
  const SaveChargeParams({
    required this.methodId,
    required this.rate,
    this.districtId,
    this.cityId,
    this.existing,
  });
  final int methodId;
  final int? districtId;
  final int? cityId;
  final double rate;
  final ShippingRate? existing;
}

class SaveChargeUseCase implements UseCase<ShippingRate, SaveChargeParams> {
  SaveChargeUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<ShippingRate>> call(SaveChargeParams p) => _repo.saveRate(
    rateId: p.existing?.shippingRateId,
    methodId: p.methodId,
    districtId: p.districtId,
    cityId: p.cityId,
    rate: p.rate,
  );
}

class DeleteChargeUseCase implements UseCase<void, int> {
  DeleteChargeUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<void>> call(int rateId) => _repo.deleteRate(rateId);
}

class SetDistrictChargesParams {
  const SetDistrictChargesParams({
    required this.methodId,
    required this.districtIds,
    required this.rate,
    this.removeAreaRates = false,
  });
  final int methodId;
  final List<int> districtIds;
  final double rate;
  final bool removeAreaRates;
}

/// One charge for any number of districts. The server takes 500 at a time,
/// so larger selections go in several calls; it stops at the first failure
/// (calls already made stay saved, and repeating them is safe).
class SetDistrictChargesUseCase
    implements UseCase<DistrictRatesResult, SetDistrictChargesParams> {
  SetDistrictChargesUseCase(this._repo);
  final ShippingRepository _repo;

  static const maxPerCall = 500;

  @override
  Future<Result<DistrictRatesResult>> call(SetDistrictChargesParams p) async {
    final ids = p.districtIds.toSet().toList();
    final rates = <ShippingRate>[];
    var removed = 0;
    for (var i = 0; i < ids.length; i += maxPerCall) {
      final chunk = ids.sublist(
        i,
        i + maxPerCall > ids.length ? ids.length : i + maxPerCall,
      );
      final r = await _repo.setDistrictRates(
        methodId: p.methodId,
        districtIds: chunk,
        rate: p.rate,
        removeAreaRates: p.removeAreaRates,
      );
      switch (r) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          rates.addAll(value.rates);
          removed += value.removedAreaRates;
      }
    }
    return Ok(DistrictRatesResult(rates: rates, removedAreaRates: removed));
  }
}
