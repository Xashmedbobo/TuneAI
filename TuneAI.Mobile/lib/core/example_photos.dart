/// Bundled sample vehicle photos for AI tuning demos (no camera/gallery needed).
class ExamplePhoto {
  final String assetPath;
  final String thumbPath;
  final String fileName;
  final String labelEn;
  final String labelUz;

  const ExamplePhoto({
    required this.assetPath,
    required this.thumbPath,
    required this.fileName,
    required this.labelEn,
    required this.labelUz,
  });
}

const List<ExamplePhoto> kExamplePhotos = [
  // Uzbekistan market favorites first
  ExamplePhoto(
    assetPath: 'assets/examples/sample_17.jpg',
    thumbPath: 'assets/examples/thumb_sample_17.jpg',
    fileName: 'sample_gentra.jpg',
    labelEn: 'Gentra',
    labelUz: 'Gentra',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_12.jpg',
    thumbPath: 'assets/examples/thumb_sample_12.jpg',
    fileName: 'sample_nexia.jpg',
    labelEn: 'Nexia',
    labelUz: 'Nexia',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_18.jpg',
    thumbPath: 'assets/examples/thumb_sample_18.jpg',
    fileName: 'sample_nexia3.jpg',
    labelEn: 'Nexia 3',
    labelUz: 'Nexia 3',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_11.jpg',
    thumbPath: 'assets/examples/thumb_sample_11.jpg',
    fileName: 'sample_cobalt.jpg',
    labelEn: 'Cobalt',
    labelUz: 'Cobalt',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_13.jpg',
    thumbPath: 'assets/examples/thumb_sample_13.jpg',
    fileName: 'sample_matiz.jpg',
    labelEn: 'Matiz',
    labelUz: 'Matiz',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_14.jpg',
    thumbPath: 'assets/examples/thumb_sample_14.jpg',
    fileName: 'sample_damas.jpg',
    labelEn: 'Damas',
    labelUz: 'Damas',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_15.jpg',
    thumbPath: 'assets/examples/thumb_sample_15.jpg',
    fileName: 'sample_malibu.jpg',
    labelEn: 'Malibu',
    labelUz: 'Malibu',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_16.jpg',
    thumbPath: 'assets/examples/thumb_sample_16.jpg',
    fileName: 'sample_tracker.jpg',
    labelEn: 'Tracker',
    labelUz: 'Tracker',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_01.jpg',
    thumbPath: 'assets/examples/thumb_sample_01.jpg',
    fileName: 'sample_sedan.jpg',
    labelEn: 'Sedan',
    labelUz: 'Sedan',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_02.jpg',
    thumbPath: 'assets/examples/thumb_sample_02.jpg',
    fileName: 'sample_coupe.jpg',
    labelEn: 'Coupe',
    labelUz: 'Kupe',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_03.jpg',
    thumbPath: 'assets/examples/thumb_sample_03.jpg',
    fileName: 'sample_hatchback.jpg',
    labelEn: 'Hatch',
    labelUz: 'Hetchbek',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_04.jpg',
    thumbPath: 'assets/examples/thumb_sample_04.jpg',
    fileName: 'sample_suv.jpg',
    labelEn: 'SUV',
    labelUz: 'SUV',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_05.jpg',
    thumbPath: 'assets/examples/thumb_sample_05.jpg',
    fileName: 'sample_muscle.jpg',
    labelEn: 'Muscle',
    labelUz: 'Muscle',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_06.jpg',
    thumbPath: 'assets/examples/thumb_sample_06.jpg',
    fileName: 'sample_sport.jpg',
    labelEn: 'Sport',
    labelUz: 'Sport',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_07.jpg',
    thumbPath: 'assets/examples/thumb_sample_07.jpg',
    fileName: 'sample_convertible.jpg',
    labelEn: 'Cabrio',
    labelUz: 'Kabriolet',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_08.jpg',
    thumbPath: 'assets/examples/thumb_sample_08.jpg',
    fileName: 'sample_truck.jpg',
    labelEn: 'Truck',
    labelUz: 'Pikap',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_09.jpg',
    thumbPath: 'assets/examples/thumb_sample_09.jpg',
    fileName: 'sample_limo.jpg',
    labelEn: 'Limo',
    labelUz: 'Limo',
  ),
  ExamplePhoto(
    assetPath: 'assets/examples/sample_10.jpg',
    thumbPath: 'assets/examples/thumb_sample_10.jpg',
    fileName: 'sample_ev.jpg',
    labelEn: 'EV',
    labelUz: 'Elektro',
  ),
];
