# language: pt
@pt
Funcionalidade: Concluir tarefa
  Como membro de um projeto
  Quero marcar uma tarefa como feita
  Para que o time veja o que falta

  Regra: AC-1 Uma tarefa aberta fica feita

    @AC-1
    Exemplo: Ana termina o relatório
      Dado que a tarefa "Relatório" está aberta
      Quando Ana conclui "Relatório"
      Então "Relatório" aparece como feita
