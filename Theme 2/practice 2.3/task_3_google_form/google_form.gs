function createInformationCollectionForm() {
  var form = FormApp.create('Форма збору інформації');
  form.setDescription('Навчальна форма для збору структурованої інформації.');

  form.addTextItem().setTitle("Ім'я").setRequired(true);
  form.addDateItem().setTitle('Дата').setRequired(true);
  form.addTextItem().setTitle('Відділ').setRequired(true);

  var emailValidation = FormApp.createTextValidation()
    .requireTextIsEmail()
    .setHelpText('Введіть коректну адресу електронної пошти.')
    .build();

  form.addTextItem()
    .setTitle('Електронна пошта')
    .setRequired(true)
    .setValidation(emailValidation);

  Logger.log('Посилання для заповнення: ' + form.getPublishedUrl());
  Logger.log('Посилання для редагування: ' + form.getEditUrl());
}
