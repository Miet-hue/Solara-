# MIT — Auditoria e evidências do SOLARA

MIT é a camada de qualidade do projeto. Ele separa verificações de runtime, testes automatizados e inspeção visual para não declarar um sistema pronto sem evidências.

## Dentro do jogo

- **F10** abre/fecha o painel MIT.
- **F9** executa a auditoria de integridade da sessão.
- **F8** salva uma captura PNG da tela atual.
- O painel mostra FPS, quantidade de nós, memória estática, verificações e nota.

Arquivos no diretório de dados do usuário do Godot:

- Relatório runtime: `user://mit/reports/mit_latest.json`
- Capturas: `user://mit/evidence/*.png`

## Testes automatizados

Com Godot 4.7 instalado e o projeto importado:

```bash
python3 tools/mit/run_mit.py --godot godot
```

O runner executa validação do projeto, testes de construção, loot, sobrevivência e multiplayer host/cliente. Os logs, JSON e Markdown ficam em `build/mit/`.

## Critério

- **APROVADO:** todas as suítes passaram.
- **APROVADO COM RESSALVAS:** pelo menos 75% das suítes passaram.
- **REPROVADO:** menos de 75% passaram.

A nota do runner mede suítes automatizadas, não qualidade artística. A revisão visual exige capturas reais e inspeção humana. Falha de infraestrutura deve ser identificada separadamente de falha de gameplay.
