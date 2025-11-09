
class UserModel {
  UserModel({
    this.uid,
    this.matricule,
    this.nom,
    this.postnom,
    this.prenom,
    this.mail,
    this.date,
    this.telephone,
    this.genre,
    this.photo
  });
  String? uid;
  String? matricule;
  String? nom;
  String? postnom;
  String? prenom;
  String? mail;
  String? telephone;
  String? date;
  String? genre;
  String? photo;


  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    uid: json["uid"] == null ? null : json["uid"],
    matricule: json["matricule"] == null ? null : json["matricule"],
    nom: json["nom"] == null ? null : json["nom"],
    postnom: json["postnom"] == null ? null : json["postnom"],
    prenom: json["prenom"] == null ? null : json["prenom"],
    mail: json["mail"] == null ? null : json["mail"],
    genre: json["genre"] == null ? null : json["genre"],
    date: json["date"] == null ? null : json["date"],
    telephone: json["telephone"] == null ? null : json["telephone"],
    photo: json["photo"] == null ? null : json["photo"],
  );

  Map<String, dynamic> toJson() => {
    "id": uid == null ? null : uid,
    "matricule": matricule == null ? null : matricule,
    "nom": nom == null ? null : nom,
    "postnom": postnom == null ? null : postnom,
    "prenom": prenom == null ? null : prenom,
    "mail": mail == null ? null : mail,
    "genre": genre == null ? null : genre,
    "date": date == null ? null : date,
    "telephone": telephone == null ? null : telephone,
    "photo": photo == null ? null : photo,
  };
}