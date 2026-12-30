# mri/

O que é nosso neste fork fica aqui, para o original continuar atualizável.

- `client/main.lua`: carrega **no lugar de `client/main.lua`** do original (que fica na pasta, sem ser carregado). Fala com os mesmos eventos do servidor. Ao atualizar o original, comparar o que mudou lá.
- `client/scene.lua`: cena de retirar e de comprar (câmera, embarque e troca do carro exposto pelo real). `client/cam.lua` é a câmera do mri_Qgarage.
- `client/place.lua` e `client/panel.lua`: marcar pontos e vagas no mundo e a ponte do painel.
- `server.lua`: ajustes (KVP `mri:settings`), vaga fixa de cada anúncio, ações do painel e a aba no mri_Qadmin. Permissão: `command.adminvehiclesales`.
- `web/`: fonte do painel (`pnpm install && pnpm build` gera `html/`, que vai no repositório).

`config/client.lua` só dá os valores iniciais: depois do primeiro salvamento no painel vale o que está salvo.
